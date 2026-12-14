USE ArenaMatchDB;
GO

/* ========================================================
   1. Función para calcular la edad
======================================================== */

CREATE OR ALTER FUNCTION seguridad.fn_CalcularEdad (
    @FechaNacimiento DATE )
RETURNS INT
AS
BEGIN
    DECLARE @Edad INT;
    SET @Edad = DATEDIFF(YEAR,@FechaNacimiento,GETDATE());

    IF DATEADD(YEAR,@Edad,@FechaNacimiento) >
       CONVERT(DATE,GETDATE())
    BEGIN
        SET @Edad = @Edad - 1;
    END;
    RETURN @Edad;
END;
GO

/* ========================================================
   2. Procedimiento para registrar usuarios
======================================================== */

CREATE OR ALTER PROCEDURE seguridad.sp_RegistrarUsuario
    @Correo VARCHAR(100),
    @Gamertag VARCHAR(50),
    @Contrasena VARCHAR(255),
    @Nombres VARCHAR(80),
    @Apellidos VARCHAR(80),
    @FechaNacimiento DATE,
    @IdRol INT
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
        IF seguridad.fn_CalcularEdad(@FechaNacimiento) < 16
            THROW 50001, 'El usuario debe tener al menos 16 años.', 1;
        IF NOT EXISTS (SELECT 1 FROM seguridad.Rol WHERE IdRol = @IdRol)
            THROW 50002, 'El rol indicado no existe.', 1;
        IF EXISTS ( SELECT 1 FROM seguridad.Usuario WHERE CorreoElectronico = @Correo
               OR Gamertag = @Gamertag)
            THROW 50003, 'El correo o gamertag ya existe.', 1;
        INSERT INTO seguridad.Usuario
        (CorreoElectronico, Gamertag, Contrasena, Nombres, Apellidos, FechaNacimiento)
        VALUES
        (@Correo, @Gamertag, @Contrasena, @Nombres, @Apellidos, @FechaNacimiento);

        DECLARE @IdUsuario INT = SCOPE_IDENTITY();

        INSERT INTO seguridad.UsuarioRol
        (IdUsuario, IdRol)
        VALUES
        (@IdUsuario, @IdRol);

        COMMIT TRANSACTION;

        SELECT @IdUsuario AS IdUsuario,
               'Usuario registrado correctamente' AS Mensaje;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO


/* ========================================================
   3. Procedimiento para crear una inscripción y su pago pendiente
======================================================== */

CREATE OR ALTER PROCEDURE competencia.sp_RegistrarInscripcion
    @IdTorneo INT,
    @IdEquipo INT
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE
            @Estado VARCHAR(25),
            @IdJuegoTorneo INT,
            @FechaInicio DATE,
            @CupoMaximo INT,
            @Costo DECIMAL(10,2),
            @IdJuegoEquipo INT,
            @EstadoEquipo VARCHAR(15),
            @TitularesRequeridos INT,
            @SuplentesMaximos INT,
            @TitularesActuales INT,
            @SuplentesActuales INT,
            @InscripcionesActuales INT;
        SELECT
            @Estado = EstadoTorneo,
            @IdJuegoTorneo = IdVideojuego,
            @FechaInicio = FechaInicio,
            @CupoMaximo = CupoMaximo,
            @Costo = CostoInscripcion
        FROM competencia.Torneo WITH (UPDLOCK,HOLDLOCK)
        WHERE IdTorneo = @IdTorneo;

        IF @Estado IS NULL
            THROW 50101, 'El torneo no existe.', 1;
        IF @Estado <> 'Inscripciones Abiertas'
            THROW 50102, 'El torneo no tiene inscripciones abiertas.', 1;
        IF CONVERT(DATE,GETDATE()) >= DATEADD(DAY,-1,@FechaInicio)
            THROW 50103, 'Las inscripciones deben cerrar 24 horas antes del torneo.', 1;

        SELECT
            @IdJuegoEquipo = IdVideojuego,
            @EstadoEquipo = EstadoEquipo
        FROM competencia.Equipo
        WHERE IdEquipo = @IdEquipo;

        IF @IdJuegoEquipo IS NULL
            THROW 50104, 'El equipo no existe.', 1;
        IF @EstadoEquipo <> 'Activo'
            THROW 50105, 'El equipo no esta activo.', 1;
        IF @IdJuegoEquipo <> @IdJuegoTorneo
            THROW 50106, 'El videojuego del equipo no coincide con el torneo.', 1;

        SELECT @TitularesRequeridos = NumTitulares, @SuplentesMaximos = MaxSuplentes
        FROM catalogo.Videojuego
        WHERE IdVideojuego = @IdJuegoTorneo
          AND Activo = 1;

        IF @TitularesRequeridos IS NULL
            THROW 50107, 'El videojuego no esta activo.', 1;

        SELECT
            @TitularesActuales =
                SUM(CASE WHEN RolEnEquipo='Titular' THEN 1 ELSE 0 END),
            @SuplentesActuales =
                SUM(CASE WHEN RolEnEquipo='Suplente' THEN 1 ELSE 0 END)
        FROM competencia.MiembroEquipo
        WHERE IdEquipo = @IdEquipo AND Activo = 1;

        SET @TitularesActuales = ISNULL(@TitularesActuales,0);
        SET @SuplentesActuales = ISNULL(@SuplentesActuales,0);

        IF @TitularesActuales <> @TitularesRequeridos
            THROW 50108, 'El roster no tiene todos los titulares requeridos.', 1;
        IF @SuplentesActuales > @SuplentesMaximos
            THROW 50109, 'El equipo excede el maximo de suplentes.', 1;
        IF EXISTS (SELECT 1 FROM competencia.Inscripcion WHERE IdTorneo = @IdTorneo AND IdEquipo = @IdEquipo)
            THROW 50110, 'El equipo ya fue inscrito en este torneo.', 1;

        SELECT @InscripcionesActuales = COUNT(*)
        FROM competencia.Inscripcion WITH (UPDLOCK,HOLDLOCK)
        WHERE IdTorneo = @IdTorneo
          AND EstadoInscripcion IN ('Pendiente','Confirmada');

        IF @InscripcionesActuales >= @CupoMaximo
            THROW 50111, 'El torneo alcanzo su cupo maximo.', 1;

        INSERT INTO competencia.Inscripcion
        (IdTorneo, IdEquipo, EstadoInscripcion)
        VALUES
        (@IdTorneo, @IdEquipo, 'Pendiente');

        DECLARE @IdInscripcion INT = SCOPE_IDENTITY();

        IF @Costo > 0
        BEGIN
            INSERT INTO finanzas.Pago
            (IdInscripcion, TipoPago, MontoUSD, FechaExpiracion, EstadoPago, Observacion)
            VALUES
            (@IdInscripcion, 'Inscripcion', @Costo, DATEADD(HOUR,48,SYSDATETIME()), 'Pendiente', 'Pago pendiente de inscripcion');
        END
        ELSE
        BEGIN
            UPDATE competencia.Inscripcion
            SET EstadoInscripcion = 'Confirmada'
            WHERE IdInscripcion = @IdInscripcion;
        END;

        COMMIT TRANSACTION;

        SELECT @IdInscripcion AS IdInscripcion,
               'Inscripcion registrada' AS Mensaje;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO

/* ========================================================
   4. Procedimiento para confirmar el pago
======================================================== */

CREATE OR ALTER PROCEDURE finanzas.sp_ConfirmarPago
    @IdPago INT
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE
            @Estado VARCHAR(20),
            @Tipo VARCHAR(20),
            @Monto DECIMAL(10,2),
            @FechaExpiracion DATETIME2,
            @IdInscripcion INT,
            @CostoTorneo DECIMAL(10,2);

        SELECT
            @Estado = p.EstadoPago,
            @Tipo = p.TipoPago,
            @Monto = p.MontoUSD,
            @FechaExpiracion = p.FechaExpiracion,
            @IdInscripcion = p.IdInscripcion
        FROM finanzas.Pago p WITH (UPDLOCK,HOLDLOCK)
        WHERE p.IdPago = @IdPago;

        IF @Estado IS NULL
            THROW 50201, 'El pago no existe.', 1;
        IF @Estado <> 'Pendiente'
            THROW 50202, 'El pago no esta pendiente.', 1;
        IF @Tipo <> 'Inscripcion'
            THROW 50203, 'El registro no corresponde a una inscripcion.', 1;
        IF @FechaExpiracion <= SYSDATETIME()
            THROW 50204, 'El pago pendiente ha expirado.', 1;

        SELECT @CostoTorneo = t.CostoInscripcion
        FROM competencia.Inscripcion i
        JOIN competencia.Torneo t
          ON t.IdTorneo = i.IdTorneo
        WHERE i.IdInscripcion = @IdInscripcion;

        IF @Monto <> @CostoTorneo
            THROW 50205, 'El monto no coincide con el costo de inscripcion.', 1;

        UPDATE finanzas.Pago
        SET EstadoPago = 'Confirmado',
            Observacion = 'Pago confirmado'
        WHERE IdPago = @IdPago;

        UPDATE competencia.Inscripcion
        SET EstadoInscripcion = 'Confirmada'
        WHERE IdInscripcion = @IdInscripcion;

        COMMIT TRANSACTION;

        SELECT 'Pago e inscripcion confirmados' AS Mensaje;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO

/* ========================================================
   5. Trigger para controlar los estados de los torneos
======================================================== */

CREATE OR ALTER TRIGGER competencia.TR_ValidarEstadoTorneo
ON competencia.Torneo
AFTER UPDATE
AS
BEGIN
    IF EXISTS(SELECT 1 FROM inserted i JOIN deleted d ON i.IdTorneo = d.IdTorneo
        WHERE(d.EstadoTorneo = 'Planificacion'
              AND i.EstadoTorneo NOT IN
              ('Planificacion','Inscripciones Abiertas','Cancelado'))
            OR
            (d.EstadoTorneo = 'Inscripciones Abiertas'
              AND i.EstadoTorneo NOT IN
              ('Inscripciones Abiertas','En Curso','Cancelado'))
            OR
            (d.EstadoTorneo = 'En Curso'
             AND i.EstadoTorneo NOT IN
             ('En Curso','Finalizado'))
            OR
            (d.EstadoTorneo IN ('Finalizado','Cancelado')
             AND i.EstadoTorneo <> d.EstadoTorneo))
    BEGIN
        THROW 50301,
        'Transicion de estado de torneo no permitida.',
        1;
    END;
END;
GO

/* ========================================================
   6. Procedimiento para programar partidas
======================================================== */

CREATE OR ALTER PROCEDURE competencia.sp_ProgramarPartida
    @IdFase INT,
    @IdEquipoLocal INT,
    @IdEquipoVisitante INT,
    @IdArbitro INT,
    @FechaHora DATETIME2,
    @Formato VARCHAR(5),
    @DuracionMinutos SMALLINT = 120
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE
            @IdTorneo INT,
            @IdJuego INT;

        IF @IdEquipoLocal = @IdEquipoVisitante
            THROW 50401, 'Los equipos deben ser diferentes.', 1;
        IF @Formato NOT IN ('BO1','BO3','BO5')
            THROW 50402, 'Formato de partida no valido.', 1;
        IF @DuracionMinutos NOT BETWEEN 1 AND 600
            THROW 50403, 'Duracion no valida.', 1;

        SELECT
            @IdTorneo = f.IdTorneo
        FROM competencia.FaseTorneo f
        JOIN competencia.Torneo t
          ON t.IdTorneo = f.IdTorneo
        WHERE f.IdFase = @IdFase
          AND t.EstadoTorneo = 'En Curso'
          AND CONVERT(DATE,@FechaHora)
              BETWEEN f.FechaInicio AND f.FechaFin;

        IF @IdTorneo IS NULL
            THROW 50404, 'La fase no existe o no esta habilitada.', 1;

        SELECT @IdJuego = IdVideojuego
        FROM competencia.Torneo
        WHERE IdTorneo = @IdTorneo;

        IF NOT EXISTS (
            SELECT 1
            FROM competencia.Equipo
            WHERE IdEquipo = @IdEquipoLocal
              AND IdVideojuego = @IdJuego
              AND EstadoEquipo = 'Activo'
        )
        OR NOT EXISTS (
            SELECT 1
            FROM competencia.Equipo
            WHERE IdEquipo = @IdEquipoVisitante
              AND IdVideojuego = @IdJuego
              AND EstadoEquipo = 'Activo'
        )
            THROW 50405, 'Los equipos no corresponden al videojuego.', 1;

        IF (
            SELECT COUNT(*)
            FROM competencia.Inscripcion
            WHERE IdTorneo = @IdTorneo
              AND IdEquipo IN (@IdEquipoLocal,@IdEquipoVisitante)
              AND EstadoInscripcion = 'Confirmada'
        ) <> 2
            THROW 50406, 'Ambos equipos deben estar inscritos y confirmados.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM seguridad.UsuarioRol ur
            JOIN seguridad.Rol r ON r.IdRol = ur.IdRol
            WHERE ur.IdUsuario = @IdArbitro
              AND r.NombreRol = 'Arbitro'
        )
            THROW 50407, 'El usuario no tiene rol de arbitro.', 1;

        /* Conflicto de interes con los equipos participantes */
        IF EXISTS (
            SELECT 1
            FROM competencia.MiembroEquipo m
            WHERE m.IdUsuario = @IdArbitro
              AND m.IdEquipo IN (@IdEquipoLocal,@IdEquipoVisitante)
              AND (
                    m.FechaSalida IS NULL
                    OR m.FechaSalida >= DATEADD(MONTH,-6,CONVERT(DATE,@FechaHora))
                  ))
            THROW 50408, 'Conflicto de interes del arbitro.', 1;

        /* Descanso minimo de 60 minutos para los equipos */
        IF EXISTS (SELECT 1 FROM competencia.Partida p
            WHERE
            (p.IdEquipoLocal IN (@IdEquipoLocal,@IdEquipoVisitante)
                OR p.IdEquipoVisitante IN (@IdEquipoLocal,@IdEquipoVisitante))
            AND p.FechaHoraProgramada <
                DATEADD(MINUTE,@DuracionMinutos+60,@FechaHora)
            AND @FechaHora <
                DATEADD(MINUTE,p.DuracionMinutos+60,p.FechaHoraProgramada))
            THROW 50409, 'Conflicto de horario o descanso insuficiente para un equipo.', 1;

        /* El arbitro no puede dirigir partidas simultaneas */
        IF EXISTS (
            SELECT 1
            FROM competencia.Partida p
            WHERE p.IdArbitro = @IdArbitro
              AND p.FechaHoraProgramada <
                  DATEADD(MINUTE,@DuracionMinutos,@FechaHora)
              AND @FechaHora <
                  DATEADD(MINUTE,p.DuracionMinutos,p.FechaHoraProgramada)
        )
            THROW 50410, 'El arbitro ya tiene una partida en ese horario.', 1;

        /* Maximo seis partidas por dia para el arbitro */
        IF (SELECT COUNT(*) FROM competencia.Partida
            WHERE IdArbitro = @IdArbitro
              AND CONVERT(DATE,FechaHoraProgramada) =
                  CONVERT(DATE,@FechaHora)) >= 6
            THROW 50411, 'El arbitro alcanzo seis partidas en el dia.', 1;

        INSERT INTO competencia.Partida
        (IdFase, IdEquipoLocal, IdEquipoVisitante, IdArbitro, FechaHoraProgramada, DuracionMinutos, Formato)
        VALUES
        (@IdFase, @IdEquipoLocal, @IdEquipoVisitante, @IdArbitro, @FechaHora, @DuracionMinutos, @Formato);

        DECLARE @IdPartida INT = SCOPE_IDENTITY();

        COMMIT TRANSACTION;

        SELECT @IdPartida AS IdPartida,
               'Partida programada correctamente' AS Mensaje;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO


/* ========================================================
   7. Procedimiento para confirmar resultados
======================================================== */

CREATE OR ALTER PROCEDURE competencia.sp_ConfirmarResultado
    @IdPartida INT,
    @IdUsuarioActor INT,
    @PuntajeLocal INT,
    @PuntajeVisitante INT,
    @EsWalkover BIT = 0
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE
            @Arbitro INT,
            @IdLocal INT,
            @IdVisitante INT,
            @Formato VARCHAR(5),
            @IdFase INT,
            @NombreFase VARCHAR(50),
            @Ganador INT,
            @ResultadoConfirmado BIT,
            @Necesario INT,
            @EsAdmin BIT = 0;

        SELECT
            @Arbitro = p.IdArbitro,
            @IdLocal = p.IdEquipoLocal,
            @IdVisitante = p.IdEquipoVisitante,
            @Formato = p.Formato,
            @IdFase = p.IdFase,
            @ResultadoConfirmado = p.ResultadoConfirmado
        FROM competencia.Partida p WITH (UPDLOCK,HOLDLOCK)
        WHERE p.IdPartida = @IdPartida;

        IF @Arbitro IS NULL
            THROW 50501, 'La partida no existe.', 1;
        IF @ResultadoConfirmado = 1
            THROW 50502, 'El resultado ya esta confirmado.', 1;
        IF @Arbitro <> @IdUsuarioActor
            THROW 50503, 'Solo el arbitro asignado puede confirmar el resultado.', 1;
        IF @PuntajeLocal < 0 OR @PuntajeVisitante < 0
            THROW 50504, 'Los puntajes no pueden ser negativos.', 1;

        SELECT @NombreFase = NombreFase
        FROM competencia.FaseTorneo
        WHERE IdFase = @IdFase;

        SET @Necesario =
            CASE @Formato
                WHEN 'BO1' THEN 1
                WHEN 'BO3' THEN 2
                WHEN 'BO5' THEN 3
            END;

        IF @EsWalkover = 1
        BEGIN
            IF (@PuntajeLocal >= @Necesario AND @PuntajeVisitante >= @Necesario)
                THROW 50505, 'Marcador de walkover no valido.', 1;
            IF @PuntajeLocal = @PuntajeVisitante
                THROW 50506, 'El walkover debe determinar un ganador.', 1;
        END;

        IF @PuntajeLocal = @PuntajeVisitante
        BEGIN
            IF @NombreFase <> 'Fase de Grupos'
                THROW 50507, 'No se permiten empates en eliminatorias.', 1;

            SET @Ganador = NULL;
        END
        ELSE
        BEGIN
            IF (@PuntajeLocal < @Necesario AND @PuntajeVisitante < @Necesario)
                THROW 50508, 'El marcador no alcanza la mayoria del formato.', 1;
            IF @PuntajeLocal >= @Necesario AND @PuntajeVisitante >= @Necesario
                THROW 50509, 'El marcador excede las condiciones del formato.', 1;
            SET @Ganador =
                CASE
                    WHEN @PuntajeLocal > @PuntajeVisitante
                    THEN @IdLocal
                    ELSE @IdVisitante
                END;
        END;

        UPDATE competencia.Partida
        SET PuntajeLocal = @PuntajeLocal,
            PuntajeVisitante = @PuntajeVisitante,
            IdEquipoGanador = @Ganador,
            EsWalkover = @EsWalkover,
            ResultadoConfirmado = 1
        WHERE IdPartida = @IdPartida;

        /* Puntos de fase de grupos */
        IF @NombreFase = 'Fase de Grupos'
        BEGIN
            DECLARE @IdTorneo INT;

            SELECT @IdTorneo = IdTorneo
            FROM competencia.FaseTorneo
            WHERE IdFase = @IdFase;

            IF @Ganador IS NULL
            BEGIN
                UPDATE competencia.Inscripcion
                SET PuntosGrupo = PuntosGrupo + 1
                WHERE IdTorneo = @IdTorneo
                  AND IdEquipo IN (@IdLocal,@IdVisitante)
                  AND EstadoInscripcion = 'Confirmada';
            END
            ELSE
            BEGIN
                UPDATE competencia.Inscripcion
                SET PuntosGrupo = PuntosGrupo + 3
                WHERE IdTorneo = @IdTorneo
                  AND IdEquipo = @Ganador
                  AND EstadoInscripcion = 'Confirmada';
            END;
        END;

        COMMIT TRANSACTION;

        SELECT 'Resultado confirmado correctamente' AS Mensaje;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO

/* ========================================================
   VISTA 1: CALENDARIO DE PARTIDAS
======================================================== */

CREATE OR ALTER VIEW competencia.vw_CalendarioPartidas
AS
SELECT
    p.IdPartida,
    t.NombreTorneo,
    f.NombreFase,
    el.NombreEquipo AS EquipoLocal,
    ev.NombreEquipo AS EquipoVisitante,
    u.Gamertag AS Arbitro,
    p.FechaHoraProgramada,
    p.Formato,
    p.PuntajeLocal,
    p.PuntajeVisitante,
    p.ResultadoConfirmado,
    p.EsWalkover
FROM competencia.Partida p
JOIN competencia.FaseTorneo f
    ON p.IdFase = f.IdFase
JOIN competencia.Torneo t
    ON f.IdTorneo = t.IdTorneo
JOIN competencia.Equipo el
    ON p.IdEquipoLocal = el.IdEquipo
JOIN competencia.Equipo ev
    ON p.IdEquipoVisitante = ev.IdEquipo
JOIN seguridad.Usuario u
    ON p.IdArbitro = u.IdUsuario;
GO

/* ========================================================
   VISTA 2: TABLA DE POSICIONES
======================================================== */

CREATE OR ALTER VIEW competencia.vw_TablaPosiciones
AS
SELECT
    t.IdTorneo,
    t.NombreTorneo,
    e.IdEquipo,
    e.NombreEquipo,
    e.TagEquipo,
    i.PuntosGrupo,
    i.PosicionFinal,
    i.EstadoInscripcion
FROM competencia.Inscripcion i
JOIN competencia.Torneo t
    ON i.IdTorneo = t.IdTorneo
JOIN competencia.Equipo e
    ON i.IdEquipo = e.IdEquipo
WHERE i.EstadoInscripcion = 'Confirmada';
GO

/* ========================================================
   VISTA 3: INSCRIPCIONES Y PAGOS
======================================================== */

CREATE OR ALTER VIEW finanzas.vw_InscripcionesPagos
AS
SELECT
    i.IdInscripcion,
    t.NombreTorneo,
    e.NombreEquipo,
    i.FechaInscripcion,
    i.EstadoInscripcion,
    p.IdPago,
    p.TipoPago,
    p.MontoUSD,
    p.EstadoPago,
    p.FechaPago,
    p.FechaExpiracion
FROM competencia.Inscripcion i
JOIN competencia.Torneo t
    ON i.IdTorneo = t.IdTorneo
JOIN competencia.Equipo e
    ON i.IdEquipo = e.IdEquipo
LEFT JOIN finanzas.Pago p
    ON i.IdInscripcion = p.IdInscripcion;
GO

/* ========================================================
   VISTA 4: RESUMEN DE TORNEOS
======================================================== */

CREATE OR ALTER VIEW competencia.vw_ResumenTorneos
AS
SELECT
    t.IdTorneo,
    t.NombreTorneo,
    v.NombreVideojuego,
    t.FechaInicio,
    t.FechaFin,
    t.EstadoTorneo,
    t.CupoMinimo,
    t.CupoMaximo,
    COUNT(i.IdInscripcion) AS TotalInscripciones,
    SUM(CASE
        WHEN i.EstadoInscripcion = 'Confirmada'
        THEN 1 ELSE 0 END) AS EquiposConfirmados
FROM competencia.Torneo t
JOIN catalogo.Videojuego v
    ON t.IdVideojuego = v.IdVideojuego
LEFT JOIN competencia.Inscripcion i
    ON t.IdTorneo = i.IdTorneo
GROUP BY
    t.IdTorneo,
    t.NombreTorneo,
    v.NombreVideojuego,
    t.FechaInicio,
    t.FechaFin,
    t.EstadoTorneo,
    t.CupoMinimo,
    t.CupoMaximo;
GO

/* ========================================================
   Otorgar permisos de acceso a los objetos
======================================================== */

GRANT SELECT ON SCHEMA::competencia TO rol_administrador;
GRANT SELECT ON SCHEMA::finanzas TO rol_administrador;
GRANT SELECT ON SCHEMA::seguridad TO rol_administrador;
GRANT SELECT ON SCHEMA::catalogo TO rol_administrador;

GRANT SELECT ON SCHEMA::competencia TO rol_jugador;
GRANT SELECT ON SCHEMA::catalogo TO rol_jugador;

GRANT SELECT ON SCHEMA::competencia TO rol_arbitro;
GRANT SELECT ON SCHEMA::catalogo TO rol_arbitro;

GRANT EXECUTE ON SCHEMA::seguridad TO rol_administrador;
GRANT EXECUTE ON SCHEMA::competencia TO rol_administrador;
GRANT EXECUTE ON SCHEMA::finanzas TO rol_administrador;

GRANT EXECUTE ON OBJECT::competencia.sp_ConfirmarResultado
TO rol_arbitro;

GRANT EXECUTE ON OBJECT::competencia.sp_ProgramarPartida
TO rol_administrador;

GRANT EXECUTE ON OBJECT::seguridad.sp_RegistrarUsuario
TO rol_administrador;

GRANT EXECUTE ON OBJECT::competencia.sp_RegistrarInscripcion
TO rol_jugador;

GRANT EXECUTE ON OBJECT::finanzas.sp_ConfirmarPago
TO rol_administrador;
GO

