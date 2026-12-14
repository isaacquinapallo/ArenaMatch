# Guía detallada para ejecutar y probar Arena-Match — Fase 4

Esta guía está dirigida al profesor y a cualquier integrante que necesite ejecutar la aplicación en su propio computador. La aplicación está hecha con Flask y se conecta a SQL Server mediante autenticación de Windows. **Cada computador puede tener un nombre de servidor distinto**: se debe configurar el nombre de la instancia local en la que se preparó `ArenaMatchDB`.

## Estructura del proyecto

```text
Proyecto Integrador/
├── Fase 2 Proyecto Integrador/                 # Entrega y antecedentes de la fase anterior
├── Fase 3 Proyecto Integrador/                 # Scripts y materiales de la base de datos
│   ├── Crear (1).sql                           # Crea ArenaMatchDB, esquemas, tablas e índices
│   ├── Proc_Vistas_Func.sql                    # Crea procedimientos, funciones y vistas
│   ├── Datos (1).sql                           # Carga los datos iniciales
│   └── Pruebas (1).sql                         # Script anterior; no usar para esta demostración
└── Fase 4 Proyecto Integrador/
    ├── Actividad/                              # Carpeta de trabajo de la aplicación
    │   ├── app.py                              # Rutas Flask y operaciones del catálogo
    │   ├── requirements.txt                    # Dependencias de Python
    │   ├── README.md                           # Instrucciones de instalación y ejecución
    │   ├── .gitignore                          # Excluye entorno virtual, caché y archivo .env
    │   ├── permisos_app.sql                    # Rol y permisos mínimos para la aplicación
    │   ├── BD/                                 # Copias de los scripts SQL de Fase 3
    │   │   ├── Crear (1).sql
    │   │   ├── Datos (1).sql
    │   │   ├── Proc_Vistas_Func.sql
    │   │   └── Pruebas (1).sql
    │   ├── Referencias/                        # Rúbrica e instrucciones de Fase 4
    │   ├── static/css/style.css                # Estilos visuales
    │   ├── templates/                          # Páginas HTML de inicio, catálogo y formularios
    │   └── tests/test_app.py                   # Pruebas unitarias de la aplicación
    └── Envio de Actividad/                     # Carpeta para compartir con el profesor
        ├── Guia_Prueba_Profesor_ArenaMatch.md  # Esta guía
        └── Codigo Fuente/                      # Copia de la aplicación para la entrega
            ├── app.py
            ├── requirements.txt
            ├── .gitignore
            ├── permisos_app.sql
            ├── DB/                             # Ubicación prevista para copias de scripts SQL
            ├── static/css/style.css
            ├── templates/
            └── tests/test_app.py
```

### Descripción de los componentes

- **`Actividad\app.py`**: inicia el servidor local de Flask y define las páginas y operaciones de videojuegos. La aplicación consulta el catálogo y permite crear, editar y desactivar videojuegos.
- **`requirements.txt`**: declara Flask y `pyodbc`, necesarios para ejecutar la aplicación y conectarse a SQL Server.
- **`permisos_app.sql`**: crea el rol `rol_app_web` y concede permisos de lectura a las vistas del panel y de lectura, inserción y actualización al catálogo.
- **`BD\Crear (1).sql`**: estructura de la base Arena-Match: esquemas, tablas, claves, restricciones e índices. Se usa solo para crear una base vacía y se debe omitir la sección de logins con contraseñas de ejemplo.
- **`BD\Proc_Vistas_Func.sql`**: objetos SQL consultados por el panel, incluidas las vistas de torneos y calendario.
- **`BD\Datos (1).sql`**: registros iniciales de demostración; se ejecuta una sola vez por base recién creada.
- **`BD\Pruebas (1).sql`**: archivo antiguo que no coincide completamente con los nombres actuales de base y objetos. No se debe ejecutar para probar esta aplicación.
- **`static\css\style.css`**: presentación visual de la interfaz.
- **`templates\`**: páginas HTML. `inicio.html` muestra el panel; `videojuegos.html` lista y busca; `form_videojuego.html` sirve para crear y editar; `base.html` contiene la estructura común; `error.html` presenta errores.
- **`tests\test_app.py`**: pruebas automatizadas de formularios, rutas, validaciones y protección CSRF. Estas pruebas no sustituyen la conexión real a SQL Server.
- **`Referencias\`**: materiales de evaluación y referencia utilizados para preparar la Fase 4; no son necesarios para iniciar la aplicación.
- **`Envio de Actividad\Codigo Fuente\`**: copia del código para entregar y ejecutar. La carpeta `DB` se reserva para incluir los scripts SQL con la entrega. Si esa carpeta está vacía en la copia que se enviará, incluya también `Actividad\BD\` o la carpeta `Fase 3 Proyecto Integrador` para que el profesor tenga los scripts de creación, vistas y datos.
- **`.venv\`**: entorno virtual creado localmente al instalar dependencias. No es código fuente ni se debe copiar entre computadores; cada persona debe crearlo en su propio equipo siguiendo esta guía.

## 1. Qué incluye la prueba

La demostración permite:

1. Abrir la aplicación web Arena-Match.
2. Consultar el catálogo de videojuegos.
3. Crear un videojuego de prueba.
4. Modificarlo desde la aplicación y comprobar el cambio en SQL Server.
5. Desactivarlo desde la aplicación y comprobar que queda con `Activo = 0`.

La acción **Desactivar** es una baja lógica: el registro permanece en la base de datos para conservar las relaciones y el historial. No equivale a borrar físicamente la fila.

## 2. Requisitos del computador

- Windows 10 u 11.
- SQL Server Express instalado y en ejecución. También se puede usar otra edición local de SQL Server.
- SQL Server Management Studio (SSMS).
- Python 3 instalado y disponible desde PowerShell con el comando `python`.
- Un controlador ODBC de Microsoft para SQL Server. La cadena de conexión de ejemplo usa `ODBC Driver 17 for SQL Server`; si el computador tiene instalada otra versión, se debe usar el nombre exacto de esa versión.
- Permiso para conectarse a SQL Server con la cuenta de Windows que ejecutará la aplicación.
- Los scripts de base de datos de Fase 3 y la carpeta de código fuente de Fase 4.

La aplicación y SQL Server se ejecutan localmente para esta demostración. Si dos personas usan computadores diferentes, cada una debe tener SQL Server y la base de datos preparada en su propio equipo, o conectarse a un servidor de red autorizado. La base instalada en el computador de un integrante **no aparece automáticamente** en el computador del otro.

## 3. Identificar el nombre de la instancia local

El nombre `DESKTOP-PAIS1Q2\SQLEXPRESS` corresponde al computador donde se preparó originalmente el proyecto. No se debe copiar ese valor sin comprobarlo: puede ser distinto en el computador del profesor o de otro integrante.

1. Abra SSMS.
2. En la ventana **Conectar con el servidor**, seleccione **Motor de base de datos** y **Autenticación de Windows**.
3. Anote exactamente el valor del campo **Nombre del servidor** y conéctese.
4. Ese mismo valor se utilizará más adelante en `SERVER=...` dentro de la variable `ARENA_MATCH_SQL_CONNECTION`.

Ejemplos de nombres locales:

| Instalación local | Nombre que podría mostrar SSMS |
|---|---|
| SQL Server Express con instancia `SQLEXPRESS` | `NOMBRE-DE-LA-PC\SQLEXPRESS` |
| Alias local de SQL Server Express | `localhost\SQLEXPRESS` |
| Instancia predeterminada | `NOMBRE-DE-LA-PC` o `localhost` |

Estos son ejemplos, no valores universales. **Use el nombre con el que efectivamente pudo conectarse desde SSMS.** Si SSMS no se conecta, primero revise que SQL Server esté instalado y que el servicio de la instancia esté iniciado. No continúe con Flask hasta que SSMS pueda conectarse a esa instancia.

## 4. Crear o verificar `ArenaMatchDB`

En SSMS, conectado a la instancia local que usará Flask, ejecute esta consulta:

```sql
SELECT name
FROM sys.databases
WHERE name = N'ArenaMatchDB';
```

- Si aparece `ArenaMatchDB`, la base ya existe. No vuelva a ejecutar la creación ni los datos iniciales sin confirmar que sea necesario.
- Si no aparece ningún resultado, créela con los scripts de Fase 3 indicados abajo.
- Si la base existe, pero faltan objetos como `catalogo.Videojuego` o las vistas `competencia.vw_ResumenTorneos` y `competencia.vw_CalendarioPartidas`, la preparación está incompleta. Revise el orden de scripts con quien administra esa instancia antes de volver a cargar datos.

### Orden de ejecución de los scripts de Fase 3

Ejecute los scripts en SSMS, **uno por uno y en este orden**:

1. **`Crear (1).sql`** — crea `ArenaMatchDB`, los esquemas, las tablas, las restricciones, los índices y los roles de base de datos. En el paquete puede aparecer como `Crear.sql`. Ejecútelo solo cuando la base aún no exista. Omita por completo la sección titulada **“Crear logins y usuarios de SQL Server”**; contiene contraseñas de ejemplo y no se necesitan para esta aplicación.
2. **`Proc_Vistas_Func.sql`** — crea los procedimientos, funciones y vistas que requiere el panel de la aplicación.
3. **`Datos (1).sql`** — carga los datos de demostración. En el paquete puede aparecer como `Datos.sql`. Ejecútelo una sola vez sobre una base recién creada para evitar insertar datos duplicados.

Los archivos originales están en `Fase 3 Proyecto Integrador`. En la copia de entrega, revise la carpeta `Codigo Fuente\DB` si allí se incluyeron los scripts. No ejecute `Pruebas (1).sql` o `Pruebas.sql` para esta demostración: es un script de pruebas anterior cuyos nombres de base, columnas u objetos no coinciden con el esquema actual de `ArenaMatchDB`.

**No elimine ni recree una base que ya tenga información importante.** La creación es para una instancia vacía preparada para la prueba. Si SSMS muestra que `ArenaMatchDB` ya existe pero no sabe si contiene información que deba conservarse, deténgase y consulte antes de modificarla.

## 5. Dar permisos a la cuenta local de Windows

La aplicación usa `Trusted_Connection=yes`; por tanto, SQL Server recibe la identidad de Windows con la que se ejecuta Flask. Esa identidad debe poder leer, insertar y actualizar `catalogo.Videojuego`, y leer las dos vistas del panel.

1. En SSMS, conéctese usando la cuenta de Windows que ejecutará Flask.
2. Ejecute el archivo `permisos_app.sql`. En el código fuente de trabajo puede estar en `Actividad\permisos_app.sql`; en la copia de entrega puede estar en `Codigo Fuente\permisos_app.sql` o en `Codigo Fuente\DB\permisos_app.sql`.
3. El script crea el rol `rol_app_web` si hace falta y le concede los permisos mínimos requeridos por la aplicación. Ejecutarlo no garantiza por sí solo que la cuenta de Windows ya tenga un usuario en la base y esté agregada al rol.
4. Si la aplicación informa de un error de permisos, un administrador de SQL Server debe agregar al rol la misma identidad que inicia Flask.

Para identificar la cuenta de Windows, abra PowerShell y ejecute:

```powershell
whoami
```

El resultado será parecido a `NOMBRE-DE-LA-PC\usuario` o `DOMINIO\usuario`. Sustituya `[NOMBRE-DE-LA-PC\usuario]` en el siguiente ejemplo por el resultado correspondiente a su computador. Ejecute este bloque conectado como administrador de SQL Server. Si el login de servidor ya existe, omita el bloque `CREATE LOGIN`; si el usuario de base de datos ya existe, omita `CREATE USER`; si ya pertenece al rol, no vuelva a ejecutar `ALTER ROLE`.

```sql
USE master;
GO
IF SUSER_ID(N'NOMBRE-DE-LA-PC\usuario') IS NULL
    CREATE LOGIN [NOMBRE-DE-LA-PC\usuario] FROM WINDOWS;
GO

USE ArenaMatchDB;
GO
IF DATABASE_PRINCIPAL_ID(N'rol_app_web') IS NULL
    CREATE ROLE rol_app_web;
GO
IF DATABASE_PRINCIPAL_ID(N'NOMBRE-DE-LA-PC\usuario') IS NULL
    CREATE USER [NOMBRE-DE-LA-PC\usuario]
        FOR LOGIN [NOMBRE-DE-LA-PC\usuario];
GO
ALTER ROLE rol_app_web ADD MEMBER [NOMBRE-DE-LA-PC\usuario];
GO
```

No escriba literalmente `NOMBRE-DE-LA-PC\usuario`: use la identidad que mostró `whoami`. Si no cuenta con permisos administrativos para crear el login o usuario, solicite al administrador de esa instancia que realice estos pasos. No use las contraseñas de ejemplo del script de Fase 3.

## 6. Abrir la carpeta correcta del código

Abra PowerShell en la carpeta que contiene **`app.py`** y **`requirements.txt`**:

- Para trabajar en la carpeta original de Fase 4: `Fase 4 Proyecto Integrador\Actividad`.
- Para probar la copia incluida en el paquete de entrega: `Fase 4 Proyecto Integrador\Envio de Actividad\Codigo Fuente`.

Compruebe que está en la carpeta correcta:

```powershell
Get-ChildItem app.py, requirements.txt
```

Si PowerShell indica que no encuentra esos archivos, cambie a la carpeta correcta antes de continuar. También puede abrir el Explorador de archivos en dicha carpeta, escribir `powershell` en la barra de direcciones y presionar Enter.

## 7. Crear el entorno e instalar dependencias

En esa ventana de PowerShell ejecute:

```powershell
python --version
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

La primera línea debe mostrar una versión de Python 3. Si PowerShell bloquea la activación del entorno virtual por la política de ejecución, puede habilitarla **solo para la ventana actual** y volver a activarlo:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\.venv\Scripts\Activate.ps1
```

Este ajuste temporal no cambia la política permanente del equipo. Si no desea activar el entorno, también puede ejecutar Python y pip desde el entorno virtual directamente:

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

No es necesario crear de nuevo `.venv` cada vez que se inicia la aplicación. En sesiones posteriores, abra PowerShell en la carpeta del código y active el entorno con `.\.venv\Scripts\Activate.ps1`.

## 8. Configurar y ejecutar Flask

Antes de ejecutar el programa, configure una clave de sesión y la conexión a **su** instancia SQL Server. En la siguiente cadena, reemplace `NOMBRE-DE-SU-SERVIDOR` por el valor exacto que anotó en el campo **Nombre del servidor** de SSMS:

```powershell
$env:FLASK_SECRET_KEY = python -c "import secrets; print(secrets.token_hex(32))"
$env:ARENA_MATCH_SQL_CONNECTION = "DRIVER={ODBC Driver 17 for SQL Server};SERVER=NOMBRE-DE-SU-SERVIDOR;DATABASE=ArenaMatchDB;Trusted_Connection=yes;TrustServerCertificate=yes;"
python app.py
```

Ejemplos de sustitución:

```powershell
# Si SSMS muestra LAPTOP-123\SQLEXPRESS:
$env:ARENA_MATCH_SQL_CONNECTION = "DRIVER={ODBC Driver 17 for SQL Server};SERVER=LAPTOP-123\SQLEXPRESS;DATABASE=ArenaMatchDB;Trusted_Connection=yes;TrustServerCertificate=yes;"

# Si SSMS muestra localhost\SQLEXPRESS:
$env:ARENA_MATCH_SQL_CONNECTION = "DRIVER={ODBC Driver 17 for SQL Server};SERVER=localhost\SQLEXPRESS;DATABASE=ArenaMatchDB;Trusted_Connection=yes;TrustServerCertificate=yes;"
```

No pegue los dos ejemplos: utilice solo el que corresponde a su instalación. `Trusted_Connection=yes` activa la autenticación de Windows. La variable `ARENA_MATCH_SQL_CONNECTION` y la clave se establecen para la ventana de PowerShell actual; si cierra esa ventana, debe establecerlas de nuevo al reiniciar la aplicación.

Si el controlador instalado es ODBC Driver 18, cambie únicamente `DRIVER={ODBC Driver 17 for SQL Server}` por `DRIVER={ODBC Driver 18 for SQL Server}`. Para ver los controladores instalados, puede ejecutar:

```powershell
Get-OdbcDriver -Name "*SQL Server*" | Select-Object Name, Platform
```

Cuando Flask inicie correctamente, deje abierta esa ventana de PowerShell. No publique la clave de sesión ni agregue credenciales a los archivos del proyecto.

## 9. Abrir la aplicación

En el mismo computador donde se ejecuta Flask:

1. Abra un navegador.
2. Visite [http://127.0.0.1:5000](http://127.0.0.1:5000).
3. Abra **Videojuegos** para consultar y administrar el catálogo.
4. Para detener el servidor al finalizar, vuelva a PowerShell y presione `Ctrl+C`.

La aplicación está configurada para escuchar localmente (`127.0.0.1`); la dirección está pensada para abrirse en el mismo computador que ejecuta Flask.

## 10. Prueba guiada y consulta SQL

Antes de crear el registro de demostración, compruebe si ya existe:

```sql
USE ArenaMatchDB;
GO

SELECT IdVideojuego, NombreVideojuego, Desarrollador,
       NumTitulares, MaxSuplentes, Activo
FROM catalogo.Videojuego
WHERE NombreVideojuego = N'Arena Match Demo F4';
```

El nombre del videojuego es único. Si ya hay un resultado, no intente crearlo otra vez: elija otro nombre de demostración y use ese mismo nombre en las consultas de verificación.

Realice la demostración:

1. En la aplicación, abra **Videojuegos** y seleccione la opción para crear un videojuego.
2. Use, por ejemplo, nombre `Arena Match Demo F4`, desarrollador `Arena-Match`, titulares `5` y suplentes `2`. Guarde el formulario.
3. En SSMS, ejecute la consulta anterior y confirme que aparece el nuevo registro con `Activo = 1`.
4. En la aplicación, edite el videojuego; por ejemplo, cambie el desarrollador a `Arena-Match Studio` y guarde.
5. Ejecute de nuevo la consulta en SSMS y compruebe que el desarrollador cambió.
6. En la aplicación, use **Desactivar** para ese videojuego.
7. Ejecute la consulta otra vez: el registro debe permanecer y mostrar `Activo = 0`.

Para mostrar todos los videojuegos, incluidos los inactivos:

```sql
USE ArenaMatchDB;
GO

SELECT IdVideojuego, NombreVideojuego, Desarrollador,
       NumTitulares, MaxSuplentes, Activo
FROM catalogo.Videojuego
ORDER BY NombreVideojuego;
```

Para mostrar solo los activos, agregue `WHERE Activo = 1` antes de `ORDER BY`. No use un `DELETE` para representar la acción **Desactivar**: la aplicación está diseñada para conservar el registro y las relaciones históricas.

## 11. Reparto sugerido del video con Brandon

- **Tú:** presenta el proyecto; crea el videojuego en la aplicación; después de que Brandon lo edite, muestra la consulta de SSMS que confirma la actualización; finalmente, desactiva el registro desde la aplicación.
- **Brandon:** explica brevemente Flask y la conexión a SQL Server; después de la creación, verifica el alta en SSMS; actualiza el videojuego desde la aplicación; al final, verifica en SSMS que `Activo = 0`.
- **Ambos:** antes de grabar, confirmen que usan el mismo nombre de videojuego en la aplicación y en la consulta. Mantengan visible la aplicación y SSMS al cambiar de pantalla; no muestren contraseñas, claves ni información privada.

Consulta que pueden volver a ejecutar después de cada operación:

```sql
USE ArenaMatchDB;
GO

SELECT IdVideojuego, NombreVideojuego, Desarrollador,
       NumTitulares, MaxSuplentes, Activo
FROM catalogo.Videojuego
WHERE NombreVideojuego = N'Arena Match Demo F4';
```

Si eligieron otro nombre porque `Arena Match Demo F4` ya existía, sustituyan el valor del filtro por el nombre utilizado en el formulario.

## 12. Problemas frecuentes

| Mensaje o síntoma | Qué revisar |
|---|---|
| SSMS no se conecta al servidor | Confirme el nombre exacto de servidor, que la instancia SQL Server esté instalada e iniciada, y que eligió autenticación de Windows. Pruebe la conexión en SSMS antes de iniciar Flask. |
| `pyodbc` no encuentra un controlador o indica que no hay controlador especificado | Instale un controlador ODBC de Microsoft para SQL Server o cambie `DRIVER={...}` por el nombre exacto que devuelve `Get-OdbcDriver`. |
| Error de inicio de sesión o `Login failed` | Flask usa la cuenta de Windows que ejecuta Python. Confirme que esa misma identidad puede conectarse a la instancia desde SSMS y que tiene login, usuario de base y membresía en `rol_app_web`. |
| `ArenaMatchDB` no existe | La base no se ha creado en esa instancia local. Ejecute los scripts de Fase 3 en el orden de la sección 4. Asegúrese de hacerlo en el mismo servidor cuyo nombre configuró después de `SERVER=`. |
| `Invalid object name` o no encuentra la tabla o vista | Verifique que `Crear (1).sql` y `Proc_Vistas_Func.sql` se ejecutaron correctamente en `ArenaMatchDB`, y que la aplicación apunta a esa misma base. |
| Permiso denegado en la tabla o en una vista | Ejecute `permisos_app.sql` y pida al administrador que agregue la identidad de Windows que ejecuta Flask al rol `rol_app_web`. |
| El nombre del videojuego ya existe | La tabla exige un nombre único. Use un nombre distinto y actualice también el filtro de la consulta SQL. |
| PowerShell no reconoce `python` | Instale Python 3 y active la opción para agregar Python al `PATH`; cierre y vuelva a abrir PowerShell. |
| La página no carga | Confirme que `python app.py` sigue ejecutándose sin error, que se abrió `http://127.0.0.1:5000` en el mismo computador y que no se cerró la ventana de PowerShell. |

Las pruebas unitarias del proyecto pueden ejecutarse con `python -m unittest discover -s tests -v` desde la carpeta del código. Son pruebas automatizadas de funciones y rutas; no reemplazan la comprobación de conexión real a la instancia local de SQL Server descrita en esta guía.
