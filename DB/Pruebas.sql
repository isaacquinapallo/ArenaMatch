USE ARENA_MATCH;
GO

/* ========================================================
   PRUEBAS ARENA-MATCH
======================================================== */

-- Verificar que las inscripciones tengan equipos y torneos
SELECT
    I.IdInscripcion,
    E.Nombre AS Equipo,
    T.Nombre AS Torneo,
    I.Estado
FROM competencia.Inscripcion I
INNER JOIN competencia.Equipo E
    ON I.IdEquipo = E.IdEquipo
INNER JOIN competencia.Torneo T
    ON I.IdTorneo = T.IdTorneo;

-- Verificar relación entre inscripciones y pagos
SELECT
    I.IdInscripcion,
    P.IdPago,
    P.Monto,
    P.Estado AS EstadoPago
FROM competencia.Inscripcion I
LEFT JOIN finanzas.Pago P
    ON I.IdInscripcion = P.IdInscripcion;

-- Identificar inscripciones sin pago
SELECT
    I.IdInscripcion,
    I.IdEquipo,
    I.IdTorneo
FROM competencia.Inscripcion I
LEFT JOIN finanzas.Pago P
    ON I.IdInscripcion = P.IdInscripcion
WHERE P.IdPago IS NULL;

-- Verificar partidas y equipos participantes
SELECT
    PA.IdPartida,
    T.Nombre AS Torneo,
    E1.Nombre AS EquipoLocal,
    E2.Nombre AS EquipoVisitante,
    PA.FechaHora,
    PA.Estado
FROM competencia.Partida PA
INNER JOIN competencia.Torneo T
    ON PA.IdTorneo = T.IdTorneo
INNER JOIN competencia.Equipo E1
    ON PA.IdEquipo1 = E1.IdEquipo
INNER JOIN competencia.Equipo E2
    ON PA.IdEquipo2 = E2.IdEquipo;

-- Verificar que los equipos inscritos pertenezcan al mismo videojuego del torneo
SELECT
    I.IdInscripcion,
    E.Nombre AS Equipo,
    T.Nombre AS Torneo
FROM competencia.Inscripcion I
INNER JOIN competencia.Equipo E
    ON I.IdEquipo = E.IdEquipo
INNER JOIN competencia.Torneo T
    ON I.IdTorneo = T.IdTorneo
WHERE E.IdVideojuego <> T.IdVideojuego;

-- Verificar integrantes de cada equipo
SELECT
    E.Nombre AS Equipo,
    U.Nombre AS Jugador,
    ME.EsCapitan
FROM competencia.MiembroEquipo ME
INNER JOIN competencia.Equipo E
    ON ME.IdEquipo = E.IdEquipo
INNER JOIN seguridad.Usuario U
    ON ME.IdUsuario = U.IdUsuario
ORDER BY E.Nombre, U.Nombre;

-- Ejecutar el procedimiento para registrar un usuario
EXEC seguridad.sp_RegistrarUsuario
    @Correo = 'usuarioprueba@arenamatch.com',
    @Gamertag = 'JugadorPrueba02',
    @Contrasena = 'asdfghjkl',
    @Nombres = 'Carlo',
    @Apellidos = 'Mendo',
    @FechaNacimiento = '2017-05-15',
    @IdRol = 2;
GO

-- Ejecutar el procedimiento para registrar una inscripción
SELECT IdTorneo, NombreTorneo, EstadoTorneo, CostoInscripcion
FROM competencia.Torneo;
GO

SELECT IdEquipo, NombreEquipo, IdVideojuego, EstadoEquipo
FROM competencia.Equipo;
GO

EXEC competencia.sp_RegistrarInscripcion
    @IdTorneo = 1,
    @IdEquipo = 1;
GO

-- Ejecutar el procedimiento para confirmar un pago
SELECT
    IdPago,
    IdInscripcion,
    MontoUSD,
    FechaExpiracion,
    EstadoPago
FROM finanzas.Pago
WHERE EstadoPago = '1';
GO

EXEC finanzas.sp_ConfirmarPago
    @IdPago = 1;
GO

-- Ejecutar el procedimiento para programar una partida

EXEC competencia.sp_ProgramarPartida
    @IdFase = 1,
    @IdEquipoLocal = 1,
    @IdEquipoVisitante = 2,
    @IdArbitro = 2,
    @FechaHora = '2026-11-10 15:00:00',
    @Formato = 'BO3',
    @DuracionMinutos = 120;
GO

-- Ejecutar el procedimiento para confirmar el resultado

EXEC competencia.sp_ConfirmarResultado
    @IdPartida = 1,
    @IdUsuarioActor = 2,
    @PuntajeLocal = 2,
    @PuntajeVisitante = 1,
    @EsWalkover = 0;
GO

-- Consultar resumen de torneos
SELECT *
FROM competencia.vw_ResumenTorneos;

-- Consultar información financiera
SELECT *
FROM finanzas.vw_InscripcionesPagos;

-- Consultar calendario de partidas
SELECT *
FROM competencia.vw_CalendarioPartidas;

-- Consultar tabla de posiciones
SELECT *
FROM competencia.vw_TablaPosiciones;
GO

-- Consultar certificado de ganador del torneo
SELECT *
FROM competencia.vw_CertificadoGanador;
GO