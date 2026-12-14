import logging
import os
import secrets
from contextlib import contextmanager

import pyodbc
from flask import (
    Flask,
    abort,
    current_app,
    flash,
    redirect,
    render_template,
    request,
    session,
    url_for,
)


class DatabaseConfigurationError(RuntimeError):
    pass


def validar_videojuego(form):
    errores = {}
    nombre = form.get("nombre", "").strip()
    desarrollador = form.get("desarrollador", "").strip()
    if not nombre:
        errores["nombre"] = "El nombre del videojuego es obligatorio."
    elif len(nombre) > 80:
        errores["nombre"] = "El nombre no puede superar 80 caracteres."
    if not desarrollador:
        errores["desarrollador"] = "El desarrollador es obligatorio."
    elif len(desarrollador) > 80:
        errores["desarrollador"] = "El desarrollador no puede superar 80 caracteres."

    valores = {}
    for campo, etiqueta, minimo in (
        ("titulares", "El número de titulares", 1),
        ("suplentes", "El número de suplentes", 0),
    ):
        try:
            valor = int(form.get(campo, ""))
            if valor < minimo or valor > 2147483647:
                raise ValueError
            valores[campo] = valor
        except ValueError:
            errores[campo] = f"{etiqueta} debe ser un entero válido (mínimo {minimo})."

    return {
        "nombre": nombre,
        "desarrollador": desarrollador,
        "titulares": valores.get("titulares"),
        "suplentes": valores.get("suplentes"),
        "activo": form.get("activo") == "on",
    }, errores


def create_app(test_config=None):
    app = Flask(__name__)
    app.config.from_mapping(
        SECRET_KEY=os.environ.get("FLASK_SECRET_KEY"),
        SQL_CONNECTION_STRING=os.environ.get("ARENA_MATCH_SQL_CONNECTION"),
    )
    if test_config:
        app.config.update(test_config)
    if not app.config.get("SECRET_KEY"):
        raise RuntimeError("Configura la variable de entorno FLASK_SECRET_KEY.")

    logging.basicConfig(level=logging.INFO)

    @contextmanager
    def database_connection():
        connection_string = current_app.config.get("SQL_CONNECTION_STRING")
        if not connection_string:
            raise DatabaseConfigurationError(
                "Configura ARENA_MATCH_SQL_CONNECTION antes de usar la aplicación."
            )
        connection = pyodbc.connect(connection_string, timeout=5)
        try:
            yield connection
        finally:
            connection.close()

    def get_videojuego(videojuego_id):
        with database_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT IdVideojuego, NombreVideojuego, Desarrollador,
                       NumTitulares, MaxSuplentes, Activo
                FROM catalogo.Videojuego
                WHERE IdVideojuego = ?
                """,
                videojuego_id,
            )
            return cursor.fetchone()

    @app.context_processor
    def inject_csrf_token():
        def csrf_token():
            token = session.get("_csrf_token")
            if token is None:
                token = secrets.token_urlsafe(32)
                session["_csrf_token"] = token
            return token

        return {"csrf_token": csrf_token}

    @app.before_request
    def protect_post_requests():
        if request.method == "POST":
            sent_token = request.form.get("csrf_token", "")
            expected_token = session.get("_csrf_token", "")
            if not sent_token or not expected_token or not secrets.compare_digest(
                sent_token, expected_token
            ):
                abort(400)

    @app.errorhandler(400)
    def bad_request(_error):
        return render_template(
            "error.html",
            titulo="Solicitud no válida",
            mensaje="No se pudo validar la solicitud. Recarga la página e inténtalo otra vez.",
        ), 400

    @app.errorhandler(DatabaseConfigurationError)
    def database_configuration_error(error):
        current_app.logger.error("%s", error)
        return render_template(
            "error.html",
            titulo="Base de datos no configurada",
            mensaje=str(error),
        ), 503

    @app.errorhandler(pyodbc.Error)
    def database_error(error):
        current_app.logger.exception("Error al comunicarse con SQL Server: %s", error)
        return render_template(
            "error.html",
            titulo="No fue posible consultar ArenaMatchDB",
            mensaje=(
                "Verifica que SQL Server esté disponible, que los scripts de Fase 3 "
                "se hayan ejecutado y que la cuenta tenga los permisos indicados en "
                "la guía de instalación."
            ),
        ), 503

    @app.get("/")
    def inicio():
        with database_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT TOP (5) IdTorneo, NombreTorneo, NombreVideojuego,
                       FechaInicio, EstadoTorneo, TotalInscripciones,
                       EquiposConfirmados
                FROM competencia.vw_ResumenTorneos
                ORDER BY FechaInicio DESC
                """
            )
            torneos = cursor.fetchall()
            cursor.execute(
                """
                SELECT TOP (5) IdPartida, NombreTorneo, NombreFase, EquipoLocal,
                       EquipoVisitante, FechaHoraProgramada, Formato,
                       PuntajeLocal, PuntajeVisitante, ResultadoConfirmado
                FROM competencia.vw_CalendarioPartidas
                ORDER BY FechaHoraProgramada DESC
                """
            )
            partidas = cursor.fetchall()
        return render_template("inicio.html", torneos=torneos, partidas=partidas)

    @app.get("/videojuegos")
    def listar_videojuegos():
        busqueda = request.args.get("q", "").strip()
        with database_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                SELECT IdVideojuego, NombreVideojuego, Desarrollador,
                       NumTitulares, MaxSuplentes, Activo
                FROM catalogo.Videojuego
                WHERE (? = '' OR NombreVideojuego LIKE ? OR Desarrollador LIKE ?)
                ORDER BY NombreVideojuego
                """,
                busqueda,
                f"%{busqueda}%",
                f"%{busqueda}%",
            )
            videojuegos = cursor.fetchall()
        return render_template(
            "videojuegos.html", videojuegos=videojuegos, busqueda=busqueda
        )

    @app.route("/videojuegos/nuevo", methods=["GET", "POST"])
    def crear_videojuego():
        if request.method == "GET":
            return render_template(
                "form_videojuego.html", videojuego=None, errores={}
            )

        datos, errores = validar_videojuego(request.form)
        if errores:
            return render_template(
                "form_videojuego.html", videojuego=datos, errores=errores
            ), 422

        try:
            with database_connection() as connection:
                cursor = connection.cursor()
                cursor.execute(
                    """
                    INSERT INTO catalogo.Videojuego
                        (NombreVideojuego, Desarrollador, NumTitulares, MaxSuplentes)
                    VALUES (?, ?, ?, ?)
                    """,
                    datos["nombre"],
                    datos["desarrollador"],
                    datos["titulares"],
                    datos["suplentes"],
                )
                connection.commit()
        except pyodbc.IntegrityError:
            current_app.logger.info(
                "El videojuego %r no se creó porque ya existe.", datos["nombre"]
            )
            flash("Ya existe un videojuego con ese nombre.", "error")
            return render_template(
                "form_videojuego.html", videojuego=datos, errores={}
            ), 409

        flash("Videojuego creado correctamente.", "success")
        return redirect(url_for("listar_videojuegos"))

    @app.route("/videojuegos/<int:videojuego_id>/editar", methods=["GET", "POST"])
    def editar_videojuego(videojuego_id):
        if request.method == "GET":
            videojuego = get_videojuego(videojuego_id)
            if videojuego is None:
                abort(404)
            return render_template(
                "form_videojuego.html", videojuego=videojuego, errores={}
            )

        datos, errores = validar_videojuego(request.form)
        if errores:
            datos["id"] = videojuego_id
            return render_template(
                "form_videojuego.html", videojuego=datos, errores=errores
            ), 422

        try:
            with database_connection() as connection:
                cursor = connection.cursor()
                cursor.execute(
                    """
                    UPDATE catalogo.Videojuego
                    SET NombreVideojuego = ?, Desarrollador = ?,
                        NumTitulares = ?, MaxSuplentes = ?, Activo = ?
                    WHERE IdVideojuego = ?
                    """,
                    datos["nombre"],
                    datos["desarrollador"],
                    datos["titulares"],
                    datos["suplentes"],
                    datos["activo"],
                    videojuego_id,
                )
                if cursor.rowcount == 0:
                    abort(404)
                connection.commit()
        except pyodbc.IntegrityError:
            current_app.logger.info(
                "La edición del videojuego %d encontró un nombre duplicado.",
                videojuego_id,
            )
            flash("Ya existe otro videojuego con ese nombre.", "error")
            datos["id"] = videojuego_id
            return render_template(
                "form_videojuego.html", videojuego=datos, errores={}
            ), 409

        flash("Cambios guardados correctamente.", "success")
        return redirect(url_for("listar_videojuegos"))

    @app.post("/videojuegos/<int:videojuego_id>/eliminar")
    def eliminar_videojuego(videojuego_id):
        with database_connection() as connection:
            cursor = connection.cursor()
            cursor.execute(
                """
                UPDATE catalogo.Videojuego
                SET Activo = 0
                WHERE IdVideojuego = ? AND Activo = 1
                """,
                videojuego_id,
            )
            if cursor.rowcount == 0:
                abort(404)
            connection.commit()
        flash(
            "Videojuego desactivado; el registro se conserva para proteger el historial.",
            "success",
        )
        return redirect(url_for("listar_videojuegos"))

    return app


app = create_app()


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=int(os.environ.get("PORT", "5000")), debug=False)
