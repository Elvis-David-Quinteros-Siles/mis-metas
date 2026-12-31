# Mis metas

App Android para recordar y cumplir metas diarias en unos 10 segundos: abrir, marcar y cerrar. Monorepo con app Flutter y servidor Spring Boot.

- Desplegar, publicar y restaurar copias: `docs/guia.md`
- Especificación de origen: `docs/especificacion.md`
- Si difieren, `spec.md` manda sobre el documento de origen: recoge las decisiones aprobadas (`P-xx`)
- Versión 1: `specs/001-version-1/`. Sigue vigente en lo que la 2 no cambia
- **Solo Android.** No se crea carpeta `ios/`, `web/` ni de escritorio.
- Versión 2: `specs/002-version-2/`, con sus cuatro partes publicadas. Cada carpeta tiene `spec.md`, `plan.md`, `data-model.md`, `contracts/schema.graphqls`, `tasks.md` y `verificacion.md`, que dice cómo se comprobó cada requisito y qué falta
- Versión 3: `specs/003-version-3/spec.md`, propuesta sin aprobar. No se escribe código de ella hasta que la persona apruebe la especificación, el plan y las tareas.
- La versión 4 no está autorizada, ni siquiera como preparación.

## Constitución

Manda sobre cualquier otro documento. Si una tarea obliga a romper una regla, detente y pregunta.

1. **La especificación va primero.** No se escribe código sin un `RF` o `RNF` que lo pida. Si cambia el comportamiento, primero cambia la especificación.
2. **Las dependencias apuntan hacia el dominio.** El dominio no importa Spring, JPA, GraphQL, Flutter, Drift ni ningún otro framework.
3. **La app funciona sin internet.** Toda acción diaria se guarda primero en el teléfono y después se sincroniza.
4. **Cada persona ve solo sus datos.** Todo caso de uso recibe el `userId` del token, nunca de un parámetro enviado por la app.
5. **Los secretos viven en el servidor.** Ni la clave de la IA ni ninguna credencial va dentro de la app o del repositorio.
6. **La IA propone y la persona decide.** Ninguna respuesta de la IA se guarda sin que la persona la acepte.
7. **Nunca se regaña.** Los textos son breves, amables y en español. Fallar un día no se muestra como fracaso.
8. **Pruebas antes de cerrar.** Una tarea termina cuando pasan sus pruebas, el análisis estático y sus criterios de aceptación.
9. **Simplicidad.** No se agregan librerías, capas ni funciones de versiones futuras sin un requisito actual.
10. **Cambios pequeños.** Un commit por tarea, con el identificador de la tarea en el mensaje.

## Forma de trabajo

1. Una sola fase de `tasks.md` a la vez, y solo con la aprobación de la persona.
2. Primero las pruebas, y comprobar que fallan; después el código.
3. El nombre de cada prueba lleva su requisito, por ejemplo `rf05_hoySinMarcarNoRompeLaRacha`.
4. Un commit por tarea: `T020: dominio de metas`. Sin líneas de coautoría ni menciones a Claude en commits o pull requests.
5. Al terminar la fase: ejecutar todas las pruebas, marcar las tareas, resumir lo hecho y esperar aprobación.
6. Ante una duda nueva, anotarla en la sección «Decisiones y supuestos» de `spec.md` y preguntar.

## Estructura

```text
mis-metas/
├── CLAUDE.md
├── docker-compose.yml          PostgreSQL en el puerto 5440; S3 local con el perfil `s3`
├── .env.example                Nombres de variables, sin valores reales
├── docs/especificacion.md
├── docs/guia.md
├── specs/{001-version-1, 002-version-2, 003-version-3}/
├── backend/                    Spring Boot, paquete com.mismetas
│   └── <módulo>/{domain, application/{port/in, port/out, service}, adapter/{in, out}}
│                               módulos: goal progress auth media ai reminder sync shared
└── app/                        Flutter
    └── lib/{app, core, features/<función>/{domain, data, presentation}}
                                funciones: auth onboarding today month goals progress reminders coach companion settings sync timer
```

## Comandos

Shell: PowerShell. En este equipo, Flutter 3.50.4 y Java 25 no están en el PATH; antes de empezar:

```powershell
$env:JAVA_HOME = 'C:\jdk-25'; $env:ANDROID_HOME = 'C:\Android\Sdk'
$env:Path = "C:\flutter-3.50.4\bin;C:\jdk-25\bin;$env:Path"
$env:GRADLE_OPTS = '-Dorg.gradle.java.home=C:/jdk-25' # Flutter está configurado con Java 17
```

No uses `C:\flutter`: es otra versión, para otros proyectos. La primera vez, copia `.env.example` como `.env` y cambia la clave.

| Para | Desde | Comando |
| --- | --- | --- |
| Levantar servicios | raíz | `docker compose up -d` |
| Ejecutar el servidor | `backend/` | `.\gradlew.bat bootRun` |
| Pruebas, ArchUnit y cobertura del servidor | `backend/` | `.\gradlew.bat check` |
| Una prueba del servidor | `backend/` | `.\gradlew.bat test --tests "*ScheduleTest"` |
| Dependencias de la app | `app/` | `flutter pub get` |
| Generar código (Drift, inyección) | `app/` | `dart run build_runner build` |
| Formato del servidor | `backend/` | `.\gradlew.bat spotlessApply` |
| Formato y análisis | `app/` | `dart format lib test test_servidor tool` y `flutter analyze` |
| Generar los sonidos otra vez | `app/` | `dart run tool/sonidos.dart` |
| Pruebas de la app | `app/` | `flutter test --coverage` |
| Cobertura del dominio de la app | `app/` | `dart run tool/cobertura_dominio.dart` |
| Una prueba de la app | `app/` | `flutter test test/ruta/archivo_test.dart` |
| Actualizar las imágenes de referencia, y revisarlas | `app/` | `flutter test --update-goldens test/goldens` |
| Dos teléfonos contra el servidor en marcha | `app/` | `flutter test test_servidor` |
| Integración, con teléfono o emulador | `app/` | `flutter test integration_test` |
| Conectar un teléfono por USB al servidor local | raíz | `adb reverse tcp:8080 tcp:8080` |
| Compilar para Android | `app/` | `flutter build apk --release` |
| Compilar con Google | `app/` | añadir `--dart-define=MISMETAS_GOOGLE_CLIENT_ID=…` |
| Medir el servidor con 50 personas | raíz, con Git Bash | `backend/carga/medir.sh <imagen>`, o el flujo «Rendimiento» de GitHub |
| Probar la imagen del servidor | raíz, con Git Bash | `docker build -t mis-metas-backend:prueba backend` y `backend/probar-imagen.sh mis-metas-backend:prueba` |

## Reglas que se olvidan fácilmente

- **Servidor:** las entidades JPA y los tipos GraphQL no salen de su adaptador. Un adaptador nunca llama a otro. La hora viene de `ClockPort`.
- **App:** un BLoC llama a casos de uso, nunca a repositorios. Los repositorios devuelven `Result<T, Failure>`. Los estados son `sealed` y se tratan con `switch`.
- **Interfaz:** Drift es la fuente de verdad. GraphQL se usa con `dio`, sin caché.
- **Fechas:** los registros usan la fecha local (`2026-12-25`), nunca un instante en UTC.
- **Desmarcar** guarda `NONE`; no borra el registro.
- **Seguridad:** un recurso ajeno responde igual que uno inexistente.
- **Registros del sistema (logs):** nunca contienen contraseñas, tokens, correos ni textos de metas.
- **Textos:** en archivos de idioma, nunca fijos en los widgets.
- **Clave de IA:** se llama `MISMETAS_AI_API_KEY`, **nunca** `ANTHROPIC_API_KEY`: Claude Code la usaría en lugar de la suscripción.
- **IA en pruebas y desarrollo:** siempre el adaptador falso.
- **Firma del APK:** la clave vive en `~/.mismetas/`, fuera del repositorio. Si falta, se firma con la de depuración, que no puede actualizar la app publicada ni entrar con Google.
