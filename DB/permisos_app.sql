USE ArenaMatchDB;
GO

IF DATABASE_PRINCIPAL_ID(N'rol_app_web') IS NULL
    CREATE ROLE rol_app_web;
GO

GRANT SELECT, INSERT, UPDATE
    ON OBJECT::catalogo.Videojuego
    TO rol_app_web;

GRANT SELECT
    ON OBJECT::competencia.vw_ResumenTorneos
    TO rol_app_web;

GRANT SELECT
    ON OBJECT::competencia.vw_CalendarioPartidas
    TO rol_app_web;
GO

/*
Antes de ejecutar:
1. Crear un login propio en SQL Server con una contraseña fuerte, o elegir una
   identidad de Windows existente. No reutilizar las contraseñas de ejemplo
   incluidas en el script de Fase 3.
2. Crear el usuario de base de datos asociado a ese login:
   CREATE USER [ArenaMatchWebUser] FOR LOGIN [ArenaMatchWebLogin];
3. Asignar el rol de mínimo privilegio:
   ALTER ROLE rol_app_web ADD MEMBER [ArenaMatchWebUser];

La aplicación no necesita DELETE: “eliminar” un videojuego lo desactiva con
UPDATE Activo = 0 para preservar referencias históricas.
*/
