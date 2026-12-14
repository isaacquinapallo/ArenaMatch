
-- ARENA-MATCH
-- DATOS DE PRUEBA

USE ArenaMatchDB;
GO

/* ========================================================
   1. INSERTAR ROLES
======================================================== */

INSERT INTO seguridad.Rol
(NombreRol,Descripcion)
VALUES
('Administrador','Administra la plataforma y los torneos'),
('Jugador','Participa en equipos y torneos'),
('Arbitro','Supervisa partidas y confirma resultados');
GO

/* ========================================================
   2. INSERTAR USUARIOS DE PRUEBA
======================================================== */

INSERT INTO seguridad.Usuario
(CorreoElectronico, Gamertag, Contrasena, Nombres, Apellidos, FechaNacimiento, EstadoCuenta)
VALUES
('admin@arenamatch.com','AdminAM',
 REPLICATE('A',64),'Carlos','Mendoza','1998-05-14','Activa'),
('arbitro@arenamatch.com','RefElena',
 REPLICATE('B',64),'Elena','Rojas','2000-08-20','Activa'),
('jugador01@arenamatch.com','Player01',
 REPLICATE('C',64),'Mateo','Salazar','2002-04-10','Activa'),
('jugador02@arenamatch.com','Player02',
 REPLICATE('D',64),'Diego','Vintimilla','2003-02-18','Activa'),
('jugador03@arenamatch.com','Player03',
 REPLICATE('E',64),'Andres','Perez','2001-06-20','Activa'),
('jugador04@arenamatch.com','Player04',
 REPLICATE('F',64),'Luis','Torres','2004-03-15','Activa'),
('jugador05@arenamatch.com','Player05',
 REPLICATE('G',64),'Daniel','Vega','2002-12-05','Activa'),
('jugador06@arenamatch.com','Player06',
 REPLICATE('H',64),'Santiago','Lopez','2003-07-22','Activa'),
('jugador07@arenamatch.com','Player07',
 REPLICATE('I',64),'Gabriel','Mora','2001-09-11','Activa'),
('jugador08@arenamatch.com','Player08',
 REPLICATE('J',64),'David','Castro','2004-01-17','Activa'),
('jugador09@arenamatch.com','Player09',
 REPLICATE('K',64),'Sebastian','Ramos','2002-10-30','Activa'),
('jugador10@arenamatch.com','Player10',
 REPLICATE('L',64),'Fernando','Vera','2003-05-12','Activa');
GO

/* ========================================================
   3. ASIGNAR ROLES A USUARIOS
======================================================== */

DECLARE @Admin INT;
DECLARE @Arbitro INT;

SELECT @Admin = IdUsuario
FROM seguridad.Usuario
WHERE Gamertag = 'AdminAM';

SELECT @Arbitro = IdUsuario
FROM seguridad.Usuario
WHERE Gamertag = 'RefElena';

INSERT INTO seguridad.UsuarioRol
(IdUsuario,IdRol)
SELECT u.IdUsuario,r.IdRol
FROM seguridad.Usuario u
JOIN seguridad.Rol r
ON
((u.Gamertag = 'AdminAM'
  AND r.NombreRol = 'Administrador') OR
 (u.Gamertag = 'RefElena'
  AND r.NombreRol = 'Arbitro') OR
 (u.Gamertag LIKE 'Player%'
  AND r.NombreRol = 'Jugador'));
GO

/* ========================================================
   4. INSERTAR VIDEOJUEGOS
======================================================== */

INSERT INTO catalogo.Videojuego
(NombreVideojuego, Desarrollador, NumTitulares, MaxSuplentes)
VALUES
('League of Legends','Riot Games',5,2),
('Valorant','Riot Games',5,2),
('EA Sports FC','EA Sports',1,1);
GO

/* ========================================================
   5. CREAR EQUIPOS
======================================================== */

DECLARE @Capitan1 INT;
DECLARE @Capitan2 INT;
DECLARE @Valorant INT;

SELECT @Capitan1 = IdUsuario
FROM seguridad.Usuario
WHERE Gamertag = 'Player01';

SELECT @Capitan2 = IdUsuario
FROM seguridad.Usuario
WHERE Gamertag = 'Player06';

SELECT @Valorant = IdVideojuego
FROM catalogo.Videojuego
WHERE NombreVideojuego = 'Valorant';

INSERT INTO competencia.Equipo
(NombreEquipo, TagEquipo, IdVideojuego, IdCapitan, Region)
VALUES
('Andes Gaming', 'AND',@Valorant, @Capitan1,'Ecuador'),
('Quito Kings', 'QKG', @Valorant, @Capitan2,'Ecuador');
GO

/* ========================================================
   6. INSERTAR MIEMBROS DE LOS EQUIPOS
======================================================== */

DECLARE @Equipo1 INT;
DECLARE @Equipo2 INT;

SELECT @Equipo1 = IdEquipo
FROM competencia.Equipo
WHERE TagEquipo = 'AND';

SELECT @Equipo2 = IdEquipo
FROM competencia.Equipo
WHERE TagEquipo = 'QKG';

INSERT INTO competencia.MiembroEquipo
(IdEquipo,IdUsuario,RolEnEquipo)
SELECT @Equipo1,IdUsuario,'Titular'
FROM seguridad.Usuario
WHERE Gamertag IN
('Player01','Player02','Player03','Player04','Player05');

INSERT INTO competencia.MiembroEquipo
(IdEquipo,IdUsuario,RolEnEquipo)
SELECT @Equipo2,IdUsuario,'Titular'
FROM seguridad.Usuario
WHERE Gamertag IN
('Player06','Player07','Player08','Player09','Player10');
GO

/* ========================================================
   7. CREAR TORNEO
======================================================== */

DECLARE @Juego INT;

SELECT @Juego = IdVideojuego
FROM catalogo.Videojuego
WHERE NombreVideojuego = 'Valorant';

INSERT INTO competencia.Torneo
(NombreTorneo, IdVideojuego, FechaInicio, FechaFin, CupoMinimo, CupoMaximo, CostoInscripcion, PremioTotal, EstadoTorneo)
VALUES
('Copa Universitaria Valorant 2026', @Juego, '2026-11-10', '2026-11-20', 2, 8, 25.00, 350.00, 'Planificacion');

DECLARE @Torneo INT = SCOPE_IDENTITY();

/* Apertura de inscripciones */

UPDATE competencia.Torneo
SET EstadoTorneo = 'Inscripciones Abiertas'
WHERE IdTorneo = @Torneo;
GO

/* ========================================================
   8. CREAR FASES DEL TORNEO
======================================================== */

DECLARE @TorneoFase INT;

SELECT @TorneoFase = IdTorneo
FROM competencia.Torneo
WHERE NombreTorneo = 'Copa Universitaria Valorant 2026';

INSERT INTO competencia.FaseTorneo
(IdTorneo, NombreFase, OrdenFase, FechaInicio, FechaFin)
VALUES
(@TorneoFase,'Fase de Grupos',1,'2026-11-10','2026-11-15'),
(@TorneoFase,'Eliminatorias',2,'2026-11-16','2026-11-20');
GO

/* ========================================================
   9. REGISTRAR INSCRIPCIONES
======================================================== */

DECLARE @TorneoIns INT;
DECLARE @EquipoA INT;
DECLARE @EquipoB INT;

SELECT @TorneoIns = IdTorneo
FROM competencia.Torneo
WHERE NombreTorneo = 'Copa Universitaria Valorant 2026';

SELECT @EquipoA = IdEquipo
FROM competencia.Equipo
WHERE TagEquipo = 'AND';

SELECT @EquipoB = IdEquipo
FROM competencia.Equipo
WHERE TagEquipo = 'QKG';

EXEC competencia.sp_RegistrarInscripcion
    @IdTorneo = @TorneoIns,
    @IdEquipo = @EquipoA;

EXEC competencia.sp_RegistrarInscripcion
    @IdTorneo = @TorneoIns,
    @IdEquipo = @EquipoB;
GO

/* ========================================================
   10. CONFIRMAR PAGOS
======================================================== */

DECLARE @PagoA INT;
DECLARE @PagoB INT;

SELECT @PagoA = p.IdPago
FROM finanzas.Pago p
JOIN competencia.Inscripcion i
ON p.IdInscripcion = i.IdInscripcion
JOIN competencia.Equipo e
ON i.IdEquipo = e.IdEquipo
WHERE e.TagEquipo = 'AND'
AND p.TipoPago = 'Inscripcion';

SELECT @PagoB = p.IdPago
FROM finanzas.Pago p
JOIN competencia.Inscripcion i
ON p.IdInscripcion = i.IdInscripcion
JOIN competencia.Equipo e
ON i.IdEquipo = e.IdEquipo
WHERE e.TagEquipo = 'QKG'
AND p.TipoPago = 'Inscripcion';

EXEC finanzas.sp_ConfirmarPago @IdPago = @PagoA;
EXEC finanzas.sp_ConfirmarPago @IdPago = @PagoB;
GO

/* ========================================================
   11. INICIAR TORNEO
======================================================== */

UPDATE competencia.Torneo
SET EstadoTorneo = 'En Curso'
WHERE NombreTorneo = 'Copa Universitaria Valorant 2026';
GO

/* ========================================================
   12. PROGRAMAR PARTIDA
======================================================== */

DECLARE @Fase INT;
DECLARE @Local INT;
DECLARE @Visitante INT;
DECLARE @Ref INT;

SELECT @Fase = IdFase
FROM competencia.FaseTorneo
WHERE NombreFase = 'Fase de Grupos'
AND IdTorneo =
(SELECT IdTorneo FROM competencia.Torneo
 WHERE NombreTorneo = 'Copa Universitaria Valorant 2026');

SELECT @Local = IdEquipo
FROM competencia.Equipo
WHERE TagEquipo = 'AND';

SELECT @Visitante = IdEquipo
FROM competencia.Equipo
WHERE TagEquipo = 'QKG';

SELECT @Ref = IdUsuario
FROM seguridad.Usuario
WHERE Gamertag = 'RefElena';

EXEC competencia.sp_ProgramarPartida
    @IdFase = @Fase,
    @IdEquipoLocal = @Local,
    @IdEquipoVisitante = @Visitante,
    @IdArbitro = @Ref,
    @FechaHora = '2026-11-11 18:00:00',
    @Formato = 'BO3',
    @DuracionMinutos = 120;
GO

/* ========================================================
   13. CONFIRMAR RESULTADO
======================================================== */

DECLARE @Partida INT;
DECLARE @ArbitroActor INT;

SELECT @Partida = IdPartida
FROM competencia.Partida
WHERE FechaHoraProgramada = '2026-11-11 18:00:00';

SELECT @ArbitroActor = IdUsuario
FROM seguridad.Usuario
WHERE Gamertag = 'RefElena';

EXEC competencia.sp_ConfirmarResultado
    @IdPartida = @Partida,
    @IdUsuarioActor = @ArbitroActor,
    @PuntajeLocal = 2,
    @PuntajeVisitante = 1,
    @EsWalkover = 0;
GO

/* ========================================================
   13.1. ASIGNAR CAMPEON AL TORNEO
======================================================== */

UPDATE competencia.Inscripcion
SET PosicionFinal = 1
WHERE IdTorneo = (
    SELECT IdTorneo 
    FROM competencia.Torneo 
    WHERE NombreTorneo = 'Copa Universitaria Valorant 2026'
)
AND IdEquipo = (
    SELECT IdEquipo 
    FROM competencia.Equipo 
    WHERE TagEquipo = 'AND'
);
GO

/* ========================================================
   14. CONSULTAS DE VERIFICACION
======================================================== */

/* Usuarios */

SELECT *
FROM seguridad.Usuario;

/* Equipos y miembros */

SELECT
    e.NombreEquipo,
    e.TagEquipo,
    u.Gamertag,
    m.RolEnEquipo,
    m.Activo
FROM competencia.Equipo e
JOIN competencia.MiembroEquipo m
    ON e.IdEquipo = m.IdEquipo
JOIN seguridad.Usuario u
    ON m.IdUsuario = u.IdUsuario
ORDER BY e.NombreEquipo,u.Gamertag;

/* Torneos */

SELECT *
FROM competencia.vw_ResumenTorneos;

/* Inscripciones y pagos */

SELECT *
FROM finanzas.vw_InscripcionesPagos;

/* Calendario */

SELECT *
FROM competencia.vw_CalendarioPartidas;

/* Tabla de posiciones */

SELECT *
FROM competencia.vw_TablaPosiciones
ORDER BY PuntosGrupo DESC;
GO

/* ========================================================
   15. PRUEBAS CRUD
======================================================== */

-- READ: consultar torneos 

SELECT IdTorneo,NombreTorneo,EstadoTorneo
FROM competencia.Torneo GO

-- UPDATE: actualizar datos descriptivos de un videojuego 

UPDATE catalogo.Videojuego
SET Desarrollador = 'Riot Games'
WHERE NombreVideojuego = 'Valorant'
GO

-- DELETE LOGICO: desactivar una cuenta 

UPDATE seguridad.Usuario
SET EstadoCuenta = 'Inactiva'
WHERE Gamertag = 'Player10';

-- COMPROBAR EL BORRADO LOGICO 

SELECT Gamertag,EstadoCuenta
FROM seguridad.Usuario
WHERE Gamertag = 'Player10';
GO

