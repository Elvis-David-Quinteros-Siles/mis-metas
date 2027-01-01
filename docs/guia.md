# Guía de Mis metas

Cómo ejecutar el proyecto, publicarlo y recuperar los datos. Los comandos del día a día y la preparación del equipo están en `CLAUDE.md`, sección «Comandos».

Esta guía no lleva direcciones ni claves: el repositorio es público (S-35).

## Ejecutar en un equipo de desarrollo

Se necesita Docker, Java 25, Flutter 3.50.4 y el SDK de Android.

1. Copia `.env.example` como `.env`, cambia la contraseña de la base y crea la clave de los tokens con el comando que está escrito en ese archivo.
2. Levanta la base, desde la raíz: `docker compose up -d`.
3. Ejecuta el servidor, desde `backend/`: `.\gradlew.bat bootRun`. Está listo cuando <http://localhost:8080/actuator/health> responde `{"status":"UP"}`.
4. Prepara la app, desde `app/`: `flutter pub get` y `dart run build_runner build`.
5. Conecta el teléfono por USB, ejecuta `adb reverse tcp:8080 tcp:8080` y después `flutter run`.

La IA usa respuestas fijas en desarrollo (`MISMETAS_AI_PROVIDER=fake`).

## Desplegar el servidor

Cada cambio en `main` que pasa la CI publica `elvisdavid10/mis-metas-backend` en Docker Hub, etiquetada con el commit.

El servidor necesita:

- PostgreSQL con una base y un usuario propios. Las tablas se crean y se actualizan solas al arrancar.
- Las variables de `.env.example`, en un `.env` que solo pueda leer quien despliega.
- Un lugar para las fotos: un almacén S3 privado o un volumen con nombre en `/fotos`. Sin él, las fotos se pierden al cambiar el contenedor.
- Para recuperar contraseñas, un servicio de correo con SMTP (`MISMETAS_MAIL_*`) y un dominio con SPF, DKIM y DMARC; sin ellos, los correos llegan a «no deseados». Con `off`, la app avisa de que ahora no se pueden enviar correos.
- Un proxy con HTTPS que **reemplace** `X-Forwarded-For` con la dirección real y acepte archivos de 6 MB. En el contenedor, `SERVER_FORWARD_HEADERS_STRATEGY=native`; sin eso, el límite de intentos trata a todos como una sola persona.

### Pasar a una versión nueva

1. Haz una copia de la base y de las fotos (ver abajo).
2. Cambia la etiqueta de la imagen en el `docker-compose.yml` del servidor por la del commit nuevo.
3. Ejecuta `docker compose up -d`.
4. Comprueba que `/actuator/health` responde `UP` y que `docker logs` no muestra errores.

### Volver a la versión anterior

Pon la etiqueta anterior y repite `docker compose up -d`. Si la versión nueva cambió las tablas (hay archivos nuevos en `backend/src/main/resources/db/migration`), restaura también la copia hecha antes de actualizar: lo registrado después de esa copia se pierde en el servidor.

## Publicar la app

1. Sube el número de compilación: `flutter build apk --release --build-number=N --dart-define=MISMETAS_API_URL=… --dart-define=MISMETAS_GOOGLE_CLIENT_ID=…`, desde `app/`.
2. Comprueba la firma: debe ser siempre la misma, o Android no actualizará la app instalada.
   `apksigner verify --print-certs app-release.apk`

La clave de firma vive en `~/.mismetas/`, fuera del repositorio. **Guarda una copia en otro lugar:** si se pierde, quien tenga la app deberá desinstalarla para instalar la siguiente versión.

## Copias de seguridad

Una copia son dos cosas: la base y las fotos. Se hace primero la base, para que ninguna foto copiada falte en ella.

Los ejemplos usan la base de desarrollo, en Git Bash y desde la raíz. En el servidor cambian el contenedor, el usuario y el nombre de la base.

```bash
docker compose exec -T postgres sh -c \
  'pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB"' > base.dump
```

Las fotos se copian con `mc mirror` si están en S3, o comprimiendo la carpeta si están en un volumen.

En el servidor, una tarea diaria (`respaldo.sh`) hace las dos copias y conserva 7 días. `respaldo.sh --prueba` restaura la última en una base temporal y cuenta lo recuperado, también lo de las versiones 2 y 3: descansos, retos, premios, áreas, metas grandes, tareas, notas y cartas. Conviene ejecutarlo después de cada versión que cambie las tablas.

> Las copias llevan, sin cifrar, las notas y las cartas de cada persona: guárdalas donde nadie más pueda leerlas.
>
> Las copias están en el mismo servidor que los datos. Protegen de un error, no de perder el servidor: conviene descargar una de vez en cuando.

## Restaurar una copia

Primero se restaura en una base nueva, sin tocar la actual:

```bash
docker compose exec -T postgres sh -c 'createdb -U "$POSTGRES_USER" restaurada'
docker compose exec -T postgres sh -c \
  'pg_restore -U "$POSTGRES_USER" -d restaurada --no-owner --no-acl --exit-on-error' < base.dump
docker compose exec -T postgres sh -c \
  'psql -U "$POSTGRES_USER" -d restaurada' <<'SQL'
select (select count(*) from users) as cuentas,
       (select count(*) from goals) as metas,
       (select count(*) from check_ins) as registros,
       (select count(*) from media_files) as fotos,
       (select count(*) from rest_days) as descansos,
       (select count(*) from challenges) as retos,
       (select count(*) from rewards) as premios,
       (select count(*) from account_gardens) as plantas,
       (select count(*) from check_ins where amount > 0) as con_cantidad,
       (select count(*) from areas) as areas,
       (select count(*) from projects) as metas_grandes,
       (select count(*) from project_steps) as pasos,
       (select count(*) from tasks) as tareas,
       (select count(*) from special_dates) as fechas,
       (select count(*) from day_focus) as dias_preparados,
       (select count(*) from day_notes) as notas,
       (select count(*) from month_reviews) as revisiones,
       (select count(*) from letters) as cartas,
       (select count(*) from wins) as logros_escritos;
SQL
```

`plantas` solo cuenta las cuentas que eliminaron alguna meta para siempre: ahí se guardan los días de esas metas (S-65). Que sea 0 es normal. `areas` cuenta solo las creadas o cambiadas: las seis de la app no se guardan. Las tareas, notas, cartas y demás cuentan también lo borrado, que queda sin texto.

Si en el servidor se restaura con un usuario administrador, añade `--role=` con el usuario de Mis metas: las tablas deben quedar a su nombre.

Si los números son los esperados:

1. Detén el servidor, para que nadie escriba mientras tanto.
2. Restaura las fotos de la misma copia en su almacén, sin borrar las que ya están.
3. Apunta `MISMETAS_DB_URL` a la base restaurada y arranca el servidor.
4. Comprueba `/actuator/health` y entra con una cuenta.
5. Conserva la base anterior unos días antes de borrarla.

**Qué no está en la copia.** La conversación con Sol, el orden de hoy, el temporizador en marcha, los filtros, y las celebraciones y ofertas ya vistas viven solo en cada teléfono.

**Qué pasa con los teléfonos.** Cada teléfono recuerda hasta qué cambio descargó. Tras restaurar una copia antigua, ese número puede ser mayor que el del servidor, y el teléfono no vería los cambios nuevos hasta alcanzarlo. Lo más seguro es cerrar sesión y volver a entrar en cada teléfono: así descarga todo otra vez. Lo que aún no se había enviado se pierde al cerrar sesión, y la app lo avisa.
