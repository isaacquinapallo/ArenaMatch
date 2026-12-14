# Manual de usuario — Arena-Match

## Iniciar la aplicación

Una vez configurado SQL Server y ejecutado `python app.py`, abre `http://127.0.0.1:5000` en el navegador.

## Consultar actividad

En **Panel** se muestran los torneos recientes y las partidas programadas. La información se obtiene de las vistas `competencia.vw_ResumenTorneos` y `competencia.vw_CalendarioPartidas`.

## Administrar videojuegos

1. Selecciona **Videojuegos** en la barra superior.
2. Usa el buscador para filtrar por nombre o desarrollador.
3. Para registrar uno, pulsa **Nuevo videojuego**, completa nombre, desarrollador, titulares y suplentes y selecciona **Guardar videojuego**.
4. Para modificarlo, pulsa **Editar**, actualiza los campos y guarda. La casilla **Videojuego activo** permite reactivar registros.
5. Para retirarlo del catálogo, pulsa **Desactivar** y confirma. La baja es lógica: el registro queda con `Activo = 0`, sin romper relaciones históricas.

## Comprobación en SQL Server

Después de guardar un cambio, ejecuta en SSMS:

```sql
USE ArenaMatchDB;
SELECT IdVideojuego, NombreVideojuego, Desarrollador,
       NumTitulares, MaxSuplentes, Activo
FROM catalogo.Videojuego
WHERE NombreVideojuego = 'Arena Match Demo F4';
```

Usa el nombre exacto que ingresaste en el formulario. `Activo = 1` significa disponible; `Activo = 0` significa desactivado.
