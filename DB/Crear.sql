-- ARENA-MATCH
-- CREACION DE BASE DE DATOS

CREATE DATABASE ArenaMatchDB;
GO

USE ArenaMatchDB;
GO

/* ========================================================
   1. CREACION DE ESQUEMAS
======================================================== */

IF SCHEMA_ID('seguridad') IS NULL
    EXEC('CREATE SCHEMA seguridad');
GO

IF SCHEMA_ID('catalogo') IS NULL
    EXEC('CREATE SCHEMA catalogo');
GO

IF SCHEMA_ID('competencia') IS NULL
    EXEC('CREATE SCHEMA competencia');
GO

IF SCHEMA_ID('finanzas') IS NULL
    EXEC('CREATE SCHEMA finanzas');
GO

/* ========================================================
   2. TABLA ROL
======================================================== */

CREATE TABLE seguridad.Rol (
IdRol INT IDENTITY(1,1) NOT NULL,
NombreRol VARCHAR(40) NOT NULL,
Descripcion VARCHAR(150) NOT NULL,
CONSTRAINT PK_Rol PRIMARY KEY (IdRol),
CONSTRAINT UQ_Rol_Nombre UNIQUE (NombreRol),
CONSTRAINT CK_Rol_Valido CHECK (NombreRol IN('Administrador','Jugador','Arbitro')))
GO

/* ========================================================
   3. TABLA USUARIO
======================================================== */

CREATE TABLE seguridad.Usuario(
IdUsuario INT IDENTITY(1,1) NOT NULL,
CorreoElectronico VARCHAR(100) NOT NULL,
Gamertag VARCHAR(50) NOT NULL,
Contrasena VARCHAR(255) NOT NULL,
Nombres VARCHAR(80) NOT NULL,
Apellidos VARCHAR(80) NOT NULL,
FechaNacimiento DATE NOT NULL,
EstadoCuenta VARCHAR(15) NOT NULL CONSTRAINT DF_Usuario_Estado DEFAULT 'Activa',
FechaRegistro DATETIME2 NOT NULL CONSTRAINT DF_Usuario_Fecha DEFAULT SYSDATETIME(),
CONSTRAINT PK_Usuario PRIMARY KEY (IdUsuario),
CONSTRAINT UQ_Usuario_Correo UNIQUE (CorreoElectronico),
CONSTRAINT UQ_Usuario_Gamertag UNIQUE (Gamertag),
CONSTRAINT CK_Usuario_Estado CHECK (EstadoCuenta IN('Activa','Suspendida','Inactiva')),
CONSTRAINT CK_Usuario_FechaNacimiento CHECK (FechaNacimiento < CONVERT(DATE, GETDATE())))
GO

/* ========================================================
   4. TABLA USUARIO_ROL
======================================================== */

CREATE TABLE seguridad.UsuarioRol (
IdUsuario INT NOT NULL,
IdRol INT NOT NULL,
FechaAsignacion DATETIME2 NOT NULL CONSTRAINT DF_UsuarioRol_Fecha DEFAULT SYSDATETIME(),
CONSTRAINT PK_UsuarioRol PRIMARY KEY (IdUsuario, IdRol),
CONSTRAINT FK_UsuarioRol_Usuario FOREIGN KEY (IdUsuario) REFERENCES seguridad.Usuario(IdUsuario),
CONSTRAINT FK_UsuarioRol_Rol FOREIGN KEY (IdRol) REFERENCES seguridad.Rol(IdRol))
GO

/* ========================================================
   5. TABLA VIDEOJUEGO
======================================================== */

CREATE TABLE catalogo.Videojuego(
IdVideojuego INT IDENTITY(1,1) NOT NULL,
NombreVideojuego VARCHAR(80) NOT NULL,
Desarrollador VARCHAR(80) NOT NULL,
NumTitulares INT NOT NULL,
MaxSuplentes INT NOT NULL,
Activo BIT NOT NULL CONSTRAINT DF_Videojuego_Activo DEFAULT 1,
CONSTRAINT PK_Videojuego PRIMARY KEY (IdVideojuego),
CONSTRAINT UQ_Videojuego_Nombre UNIQUE (NombreVideojuego),
CONSTRAINT CK_Videojuego_Plantilla CHECK (NumTitulares >= 1 AND MaxSuplentes >= 0))
GO

/* ========================================================
   6. TABLA EQUIPO
======================================================== */

CREATE TABLE competencia.Equipo (
IdEquipo INT IDENTITY(1,1) NOT NULL,
NombreEquipo VARCHAR(80) NOT NULL,
TagEquipo VARCHAR(10) NOT NULL,
IdVideojuego INT NOT NULL,
IdCapitan INT NOT NULL,
Region VARCHAR(50) NOT NULL,
FechaCreacion DATETIME2 NOT NULL CONSTRAINT DF_Equipo_Fecha DEFAULT SYSDATETIME(),
EstadoEquipo VARCHAR(15) NOT NULL CONSTRAINT DF_Equipo_Estado DEFAULT 'Activo',
CONSTRAINT PK_Equipo PRIMARY KEY (IdEquipo),
CONSTRAINT UQ_Equipo_Nombre UNIQUE (NombreEquipo),
CONSTRAINT UQ_Equipo_Tag UNIQUE (TagEquipo),
CONSTRAINT FK_Equipo_Videojuego FOREIGN KEY (IdVideojuego) REFERENCES catalogo.Videojuego(IdVideojuego),
CONSTRAINT FK_Equipo_Capitan FOREIGN KEY (IdCapitan) REFERENCES seguridad.Usuario(IdUsuario),
CONSTRAINT CK_Equipo_Estado CHECK (EstadoEquipo IN('Activo','Inactivo','Disuelto')))
GO

/* ========================================================
   7. TABLA MIEMBRO_EQUIPO
======================================================== */

CREATE TABLE competencia.MiembroEquipo(
IdMiembro INT IDENTITY(1,1) NOT NULL,
IdEquipo INT NOT NULL,
IdUsuario INT NOT NULL,
RolEnEquipo VARCHAR(15) NOT NULL,
FechaIngreso DATE NOT NULL  CONSTRAINT DF_Miembro_Fecha DEFAULT CONVERT(DATE,GETDATE()),
FechaSalida DATE NULL,
Activo BIT NOT NULL CONSTRAINT DF_Miembro_Activo DEFAULT 1,
CONSTRAINT PK_MiembroEquipo PRIMARY KEY (IdMiembro),
CONSTRAINT FK_Miembro_Equipo FOREIGN KEY (IdEquipo) REFERENCES competencia.Equipo(IdEquipo),
CONSTRAINT FK_Miembro_Usuario FOREIGN KEY (IdUsuario) REFERENCES seguridad.Usuario(IdUsuario),
CONSTRAINT CK_Miembro_Rol CHECK (RolEnEquipo IN ('Titular','Suplente')),
CONSTRAINT CK_Miembro_Fechas CHECK (FechaSalida IS NULL OR FechaSalida >= FechaIngreso),
CONSTRAINT CK_Miembro_ActivoFecha CHECK ((Activo = 1 AND FechaSalida IS NULL) OR
(Activo = 0 AND FechaSalida IS NOT NULL)))
GO

/* ========================================================
   8. TABLA TORNEO
======================================================== */

CREATE TABLE competencia.Torneo (
IdTorneo INT IDENTITY(1,1) NOT NULL,
NombreTorneo VARCHAR(120) NOT NULL,
IdVideojuego INT NOT NULL,
FechaInicio DATE NOT NULL,
FechaFin DATE NOT NULL,
CupoMinimo INT NOT NULL,
CupoMaximo INT NOT NULL,
CostoInscripcion DECIMAL(10,2) NOT NULL,
PremioTotal DECIMAL(10,2) NOT NULL CONSTRAINT DF_Torneo_Premio DEFAULT 0,
EstadoTorneo VARCHAR(25) NOT NULL CONSTRAINT DF_Torneo_Estado DEFAULT 'Planificacion',
CONSTRAINT PK_Torneo PRIMARY KEY (IdTorneo),
CONSTRAINT FK_Torneo_Videojuego FOREIGN KEY (IdVideojuego) REFERENCES catalogo.Videojuego(IdVideojuego),
CONSTRAINT CK_Torneo_Fechas CHECK (FechaFin >= FechaInicio),
CONSTRAINT CK_Torneo_Cupos CHECK (CupoMinimo >= 2 AND CupoMaximo >= CupoMinimo),
CONSTRAINT CK_Torneo_Montos CHECK (CostoInscripcion >= 0 AND PremioTotal >= 0),
CONSTRAINT CK_Torneo_Estado CHECK (EstadoTorneo IN('Planificacion','Inscripciones Abiertas','En Curso','Finalizado','Cancelado')))
GO

/* ========================================================
   9. TABLA FASE_TORNEO
======================================================== */

CREATE TABLE competencia.FaseTorneo(
IdFase INT IDENTITY(1,1) NOT NULL,
IdTorneo INT NOT NULL,
NombreFase VARCHAR(50) NOT NULL,
OrdenFase INT NOT NULL,
FechaInicio DATE NOT NULL,
FechaFin DATE NOT NULL,
CONSTRAINT PK_FaseTorneo PRIMARY KEY (IdFase),
CONSTRAINT FK_Fase_Torneo FOREIGN KEY (IdTorneo) REFERENCES competencia.Torneo(IdTorneo),
CONSTRAINT UQ_Fase_Orden UNIQUE (IdTorneo, OrdenFase),
CONSTRAINT CK_Fase_Orden CHECK (OrdenFase >= 1),
CONSTRAINT CK_Fase_Fechas CHECK (FechaFin >= FechaInicio))
GO

/* ========================================================
   10. TABLA INSCRIPCION
======================================================== */

CREATE TABLE competencia.Inscripcion(
IdInscripcion INT IDENTITY(1,1) NOT NULL,
IdTorneo INT NOT NULL,
IdEquipo INT NOT NULL,
FechaInscripcion DATETIME2 NOT NULL CONSTRAINT DF_Inscripcion_Fecha DEFAULT SYSDATETIME(),
EstadoInscripcion VARCHAR(20) NOT NULL CONSTRAINT DF_Inscripcion_Estado DEFAULT 'Pendiente',
PuntosGrupo INT NOT NULL CONSTRAINT DF_Inscripcion_Puntos DEFAULT 0,
PosicionFinal INT NULL,
CONSTRAINT PK_Inscripcion PRIMARY KEY (IdInscripcion),
CONSTRAINT FK_Inscripcion_Torneo FOREIGN KEY (IdTorneo) REFERENCES competencia.Torneo(IdTorneo),
CONSTRAINT FK_Inscripcion_Equipo FOREIGN KEY (IdEquipo) REFERENCES competencia.Equipo(IdEquipo),
CONSTRAINT UQ_Inscripcion_EquipoTorneo UNIQUE (IdTorneo, IdEquipo),
CONSTRAINT CK_Inscripcion_Estado CHECK (EstadoInscripcion IN('Pendiente','Confirmada','Cancelada')),
CONSTRAINT CK_Inscripcion_Podio CHECK (PosicionFinal IS NULL OR PosicionFinal IN (1,2,3)),
CONSTRAINT CK_Inscripcion_Puntos CHECK (PuntosGrupo >= 0))
GO

/* ========================================================
   11. TABLA PARTIDA
======================================================== */

CREATE TABLE competencia.Partida (
IdPartida INT IDENTITY(1,1) NOT NULL,
IdFase INT NOT NULL,
IdEquipoLocal INT NOT NULL,
IdEquipoVisitante INT NOT NULL,
IdArbitro INT NOT NULL,
FechaHoraProgramada DATETIME2 NOT NULL,
DuracionMinutos SMALLINT NOT NULL CONSTRAINT DF_Partida_Duracion DEFAULT 120,
Formato VARCHAR(5) NOT NULL CONSTRAINT DF_Partida_Formato DEFAULT 'BO3',
PuntajeLocal INT NOT NULL DEFAULT 0,
PuntajeVisitante INT NOT NULL DEFAULT 0,
IdEquipoGanador INT NULL,
EsWalkover BIT NOT NULL DEFAULT 0,
ResultadoConfirmado BIT NOT NULL DEFAULT 0,
CONSTRAINT PK_Partida PRIMARY KEY (IdPartida),
CONSTRAINT FK_Partida_Fase FOREIGN KEY (IdFase) REFERENCES competencia.FaseTorneo(IdFase),
CONSTRAINT FK_Partida_Local FOREIGN KEY (IdEquipoLocal) REFERENCES competencia.Equipo(IdEquipo),
CONSTRAINT FK_Partida_Visitante FOREIGN KEY (IdEquipoVisitante) REFERENCES competencia.Equipo(IdEquipo),
CONSTRAINT FK_Partida_Arbitro FOREIGN KEY (IdArbitro) REFERENCES seguridad.Usuario(IdUsuario),
CONSTRAINT FK_Partida_Ganador FOREIGN KEY (IdEquipoGanador) REFERENCES competencia.Equipo(IdEquipo),
CONSTRAINT CK_Partida_Equipos CHECK (IdEquipoLocal <> IdEquipoVisitante),
CONSTRAINT CK_Partida_Formato CHECK (Formato IN ('BO1','BO3','BO5')),
CONSTRAINT CK_Partida_Puntajes CHECK (PuntajeLocal >= 0 AND PuntajeVisitante >= 0),
CONSTRAINT CK_Partida_Duracion CHECK (DuracionMinutos BETWEEN 1 AND 600),
CONSTRAINT CK_Partida_Ganador CHECK (IdEquipoGanador IS NULL
            OR IdEquipoGanador IN (IdEquipoLocal,IdEquipoVisitante)))
GO

/* ========================================================
   12. TABLA PAGO
======================================================== */

CREATE TABLE finanzas.Pago (
IdPago INT IDENTITY(1,1) NOT NULL,
IdInscripcion INT NOT NULL,
TipoPago VARCHAR(20) NOT NULL,
MontoUSD DECIMAL(10,2) NOT NULL,
FechaPago DATETIME2 NOT NULL CONSTRAINT DF_Pago_Fecha DEFAULT SYSDATETIME(),
FechaExpiracion DATETIME2 NULL,
EstadoPago VARCHAR(20) NOT NULL CONSTRAINT DF_Pago_Estado DEFAULT 'Pendiente',
Observacion VARCHAR(200) NULL,
CONSTRAINT PK_Pago PRIMARY KEY (IdPago),
CONSTRAINT FK_Pago_Inscripcion FOREIGN KEY (IdInscripcion) REFERENCES competencia.Inscripcion(IdInscripcion),
CONSTRAINT CK_Pago_Tipo CHECK (TipoPago IN('Inscripcion','Reembolso','Premio')),
CONSTRAINT CK_Pago_Monto CHECK (MontoUSD > 0),
CONSTRAINT CK_Pago_Estado CHECK (EstadoPago IN('Pendiente','Confirmado','Rechazado','Reembolsado')),
CONSTRAINT CK_Pago_Expiracion CHECK (FechaExpiracion IS NULL OR FechaExpiracion > FechaPago))
GO

/* ========================================================
   13. INDICES
======================================================== */

CREATE INDEX IX_Equipo_Videojuego
ON competencia.Equipo(IdVideojuego);

CREATE INDEX IX_Miembro_Usuario_Activo
ON competencia.MiembroEquipo(IdUsuario,Activo);

CREATE INDEX IX_Miembro_Equipo_Activo
ON competencia.MiembroEquipo(IdEquipo,Activo);

CREATE INDEX IX_Torneo_Estado_Fecha
ON competencia.Torneo(EstadoTorneo,FechaInicio);

CREATE INDEX IX_Fase_Torneo
ON competencia.FaseTorneo(IdTorneo,OrdenFase);

CREATE INDEX IX_Inscripcion_Torneo_Estado
ON competencia.Inscripcion(IdTorneo,EstadoInscripcion);

CREATE INDEX IX_Partida_Fecha
ON competencia.Partida(FechaHoraProgramada);

CREATE INDEX IX_Partida_Arbitro_Fecha
ON competencia.Partida(IdArbitro,FechaHoraProgramada);

CREATE INDEX IX_Pago_Inscripcion_Estado
ON finanzas.Pago(IdInscripcion,EstadoPago);

CREATE UNIQUE INDEX UX_Pago_Inscripcion_Unico
ON finanzas.Pago(IdInscripcion)
WHERE TipoPago = 'Inscripcion';
GO

/* ========================================================
   14. ROLES DE SEGURIDAD DE BASE DE DATOS
======================================================== */
CREATE ROLE rol_administrador;
CREATE ROLE rol_jugador;
CREATE ROLE rol_arbitro;
GO

/* ========================================================
   Crear logins y usuarios de SQL Server
======================================================== */
USE master
GO

CREATE LOGIN ArenaMatchAdminLogin WITH PASSWORD = 'AdminLogin',
CHECK_POLICY = ON;
GO

CREATE LOGIN ArenaMatchJugadorLogin WITH PASSWORD = 'JugadorLogin',
CHECK_POLICY = ON;
GO

CREATE LOGIN ArenaMatchArbitroLogin WITH PASSWORD = 'ArbitroLogin',
CHECK_POLICY = ON;
GO

USE ArenaMatchDB
GO

CREATE USER ArenaMatchAdminUser FOR LOGIN ArenaMatchAdminLogin;
CREATE USER ArenaMatchJugadorUser FOR LOGIN ArenaMatchJugadorLogin;
CREATE USER ArenaMatchArbitroUser FOR LOGIN ArenaMatchArbitroLogin;
GO

ALTER ROLE rol_administrador ADD MEMBER ArenaMatchAdminUser;
ALTER ROLE rol_jugador ADD MEMBER ArenaMatchJugadorUser;
ALTER ROLE rol_arbitro ADD MEMBER ArenaMatchArbitroUser;
GO

