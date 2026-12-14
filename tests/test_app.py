import os
import unittest
from types import SimpleNamespace
from unittest.mock import patch

os.environ.setdefault("FLASK_SECRET_KEY", "solo-para-pruebas-locales")

from app import create_app, validar_videojuego


class VideojuegoValidationTests(unittest.TestCase):
    def test_valid_game_keeps_business_values(self):
        datos, errores = validar_videojuego(
            {
                "nombre": "  Valorant  ",
                "desarrollador": "Riot Games",
                "titulares": "5",
                "suplentes": "2",
                "activo": "on",
            }
        )
        self.assertEqual(errores, {})
        self.assertEqual(datos["nombre"], "Valorant")
        self.assertEqual(datos["titulares"], 5)
        self.assertTrue(datos["activo"])

    def test_invalid_required_fields_and_team_sizes_are_reported(self):
        _datos, errores = validar_videojuego(
            {"nombre": "", "desarrollador": "", "titulares": "0", "suplentes": "-1"}
        )
        self.assertEqual(
            set(errores), {"nombre", "desarrollador", "titulares", "suplentes"}
        )

    def test_oversized_names_are_rejected(self):
        _datos, errores = validar_videojuego(
            {
                "nombre": "N" * 81,
                "desarrollador": "D" * 81,
                "titulares": "5",
                "suplentes": "2",
            }
        )
        self.assertIn("nombre", errores)
        self.assertIn("desarrollador", errores)


class RequestProtectionTests(unittest.TestCase):
    def setUp(self):
        self.app = create_app(
            {
                "TESTING": True,
                "SECRET_KEY": "test-key",
                "SQL_CONNECTION_STRING": "connection-string-used-only-by-mocks",
            }
        )
        self.client = self.app.test_client()

    def test_post_without_csrf_token_is_rejected_before_database_access(self):
        response = self.client.post("/videojuegos/1/eliminar")
        self.assertEqual(response.status_code, 400)
        self.assertIn("Solicitud no válida".encode(), response.data)

    def csrf_token(self):
        self.client.get("/videojuegos/nuevo")
        with self.client.session_transaction() as browser_session:
            return browser_session["_csrf_token"]

    def test_create_form_renders_with_csrf_token(self):
        response = self.client.get("/videojuegos/nuevo")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b'name="csrf_token"', response.data)
        self.assertIn(b"Registrar videojuego", response.data)

    def test_edit_form_renders_existing_database_row(self):
        connection = unittest.mock.MagicMock()
        connection.cursor.return_value.fetchone.return_value = SimpleNamespace(
            IdVideojuego=7,
            NombreVideojuego="Valorant",
            Desarrollador="Riot Games",
            NumTitulares=5,
            MaxSuplentes=2,
            Activo=True,
        )
        with patch("app.pyodbc.connect", return_value=connection):
            response = self.client.get("/videojuegos/7/editar")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b'value="Valorant"', response.data)
        self.assertIn(b'value="Riot Games"', response.data)

    def test_catalog_page_renders_from_database(self):
        connection = unittest.mock.MagicMock()
        connection.cursor.return_value.fetchall.return_value = []
        with patch("app.pyodbc.connect", return_value=connection):
            response = self.client.get("/videojuegos?q=valorant")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"No se encontraron videojuegos", response.data)

    def test_dashboard_queries_and_renders_tournament_views(self):
        connection = unittest.mock.MagicMock()
        connection.cursor.return_value.fetchall.return_value = []
        with patch("app.pyodbc.connect", return_value=connection):
            response = self.client.get("/")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"Torneos recientes", response.data)
        self.assertIn(b"Partidas programadas", response.data)
        self.assertEqual(connection.cursor.return_value.execute.call_count, 2)

    def test_create_inserts_the_validated_video_game(self):
        connection = unittest.mock.MagicMock()
        with patch("app.pyodbc.connect", return_value=connection):
            response = self.client.post(
                "/videojuegos/nuevo",
                data={
                    "csrf_token": self.csrf_token(),
                    "nombre": "Arena Demo",
                    "desarrollador": "Arena Studio",
                    "titulares": "5",
                    "suplentes": "2",
                },
            )

        self.assertEqual(response.status_code, 302)
        executed_sql, *parameters = connection.cursor.return_value.execute.call_args.args
        self.assertIn("INSERT INTO catalogo.Videojuego", executed_sql)
        self.assertEqual(parameters, ["Arena Demo", "Arena Studio", 5, 2])
        connection.commit.assert_called_once()

    def test_edit_updates_the_video_game_by_id(self):
        connection = unittest.mock.MagicMock()
        connection.cursor.return_value.rowcount = 1
        with patch("app.pyodbc.connect", return_value=connection):
            response = self.client.post(
                "/videojuegos/7/editar",
                data={
                    "csrf_token": self.csrf_token(),
                    "nombre": "Arena Demo",
                    "desarrollador": "Arena Studio",
                    "titulares": "5",
                    "suplentes": "2",
                    "activo": "on",
                },
            )

        self.assertEqual(response.status_code, 302)
        executed_sql, *parameters = connection.cursor.return_value.execute.call_args.args
        self.assertIn("UPDATE catalogo.Videojuego", executed_sql)
        self.assertEqual(parameters, ["Arena Demo", "Arena Studio", 5, 2, True, 7])
        connection.commit.assert_called_once()

    def test_delete_is_a_logical_deactivation_not_a_sql_delete(self):
        connection = unittest.mock.MagicMock()
        connection.cursor.return_value.rowcount = 1
        with patch("app.pyodbc.connect", return_value=connection):
            response = self.client.post(
                "/videojuegos/7/eliminar",
                data={"csrf_token": self.csrf_token()},
            )

        self.assertEqual(response.status_code, 302)
        executed_sql, videojuego_id = connection.cursor.return_value.execute.call_args.args
        self.assertIn("UPDATE catalogo.Videojuego", executed_sql)
        self.assertIn("SET Activo = 0", executed_sql)
        self.assertNotIn("DELETE FROM", executed_sql)
        self.assertEqual(videojuego_id, 7)
        connection.commit.assert_called_once()


if __name__ == "__main__":
    unittest.main()
