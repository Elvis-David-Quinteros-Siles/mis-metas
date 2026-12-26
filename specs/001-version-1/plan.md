# Plan técnico: versión 1

**Estado:** avance en `tasks.md` · Las decisiones `P-xx` y los supuestos `S-xx` están en `spec.md`.

## Arquitectura

```text
APP FLUTTER
  Presentación (pantallas y BLoC)  -->  Dominio  <--  Datos (repositorios y sincronización)
  Datos --> Drift (SQLite)
  Datos --> Servidor, por HTTPS con JWT

SERVIDOR SPRING BOOT
  Adaptadores de entrada  -->  Aplicación y dominio  <--  Adaptadores de salida
  (GraphQL, REST, Security)    (casos de uso y puertos)    (JPA, archivos, IA)
  Adaptadores de salida --> PostgreSQL, archivos S3 y API de IA
```

Drift es la fuente de verdad de la interfaz. PostgreSQL es la copia compartida entre teléfonos.

## Tecnologías

Comprobadas y fijadas en T001 el 2026-12-25.

| Parte | Versión | Nota |
| --- | --- | --- |
| App | Flutter 3.50.4, Dart 3.14.4 | En este equipo: `C:\flutter-3.50.4`. Admite API 24; se fija API 26 (RNF-06) |
| Componentes | `material_ui` 1.14.0 | |
| Servidor | Spring Boot 4.2.1, Java 25 | En este equipo: `C:\jdk-25`. Spring Boot admite de Java 17 a 27 |
| Construcción | Gradle 9.9.4 con wrapper | |
| Formato del servidor | Spotless 8.12.0 con google-java-format 2.0.0 | |
| API | Spring for GraphQL 2.1.1, `graphql-java-extended-scalars` 24.1 | Los escalares funcionan con graphql-java 26.2 (T022). Límites: profundidad 8 y complejidad 200 |
| Base de datos | PostgreSQL 18.7, Flyway 12.11.0 | |
| Pruebas | Testcontainers 2.0.5, ArchUnit 1.5.1, JUnit 6.1.3 | La base de pruebas vive en memoria |
| Archivos | Disco en desarrollo, S3 compatible en producción | S3 local: SeaweedFS 4.48. Clientes: AWS SDK 2.61.7 y TwelveMonkeys 3.15.3 para leer WebP |
| Imágenes | Por elegir en T060 | Java no lee WebP sin una librería adicional |
| IA | API de Claude desde el servidor, con su SDK oficial de Java (`anthropic-java` 3.27) | `claude-opus-5-6` con esfuerzo bajo; `MISMETAS_AI_MODEL` lo cambia |

### Paquetes de la app

Todos se resuelven juntos con Flutter 3.50.4:

| Uso | Paquetes |
| --- | --- |
| Estado e inyección | `flutter_bloc` 9.1.4, `equatable` 3.0.0, `get_it` 9.3.0, `injectable` 3.0.0 |
| Datos | `drift` 2.36.0, `flutter_secure_storage` 11.2.0, `dio` 5.11.1 |
| Rutas | `go_router` 18.2.1 |
| Avisos | `flutter_local_notifications` 23.2.0, `timezone` 0.11.2 |
| Fotos | `image_picker` 1.2.4, `flutter_image_compress` 2.5.1 |
| Conexión y zona horaria ➕ | `connectivity_plus` 7.3.2, `flutter_timezone` 5.1.1 |
| Generadores | `build_runner` 2.16.2+1, `injectable_generator` 3.1.4, `drift_dev` 2.36.0 |
| Pruebas | `bloc_test` 10.0.2, `mocktail` 1.0.5, `integration_test` |

- ➕ No estaban en el documento de origen; hacen falta para RF-12 y RF-06.
- `build_runner` se queda por debajo de 2.17.1, porque `injectable_generator` 3.1.4 todavía no lo admite.
- Las pocas operaciones GraphQL se envían con `dio`, que ya comparte la sesión. No hay caché que apagar ni código que generar, y la prueba con el servidor real comprueba el contrato (T042).
- Cada paquete se instala en la fase que lo necesita.

## Servidor

### Módulos

`goal`, `auth`, `media`, `ai`, `reminder`, `sync` y `shared`, bajo `com.mismetas`. Cada módulo de negocio contiene:

```text
domain/                     Solo Java
application/port/in/        Casos de uso
application/port/out/       Puertos de salida
application/service/        Implementación y transacciones
adapter/in/{graphql,rest}/  Controladores y mappers
adapter/out/...             JPA, archivos, IA
```

### Reglas que ArchUnit comprueba

- `domain` no depende de Spring, JPA ni GraphQL.
- `application` depende de `domain` y de sus puertos. Única excepción: `@Transactional`, porque las transacciones se aplican aquí.
- Los servicios se registran desde clases de configuración, sin anotaciones de Spring en ellos.
- `adapter` depende de `application`; un adaptador no usa otro adaptador.
- Las entidades JPA y los tipos GraphQL no salen de su adaptador.
- Nadie llama a `Instant.now()` ni equivalentes, salvo el adaptador de `ClockPort`.

### Rutas

| Ruta | Acceso | Entrada | Respuesta |
| --- | --- | --- | --- |
| `POST /auth/register` | Pública, con límite | `email`, `password`, `timeZone` | 201 con tokens |
| `POST /auth/login` | Pública, con límite | `email`, `password` | 200 con tokens; 401 igual para correo o contraseña |
| `POST /auth/google` | Pública, con límite | `idToken`, `timeZone`, `password` solo para unir | 200 con tokens; 401; 409 `LINK_REQUIRED`; 503 si Google no está disponible |
| `POST /auth/refresh` | Pública, exige token de renovación | `refreshToken` | 200 con tokens; 401 |
| `POST /auth/logout` | Pública, exige token de renovación | `refreshToken` | 204, también si ya estaba revocado |
| `POST /graphql` | Con JWT | `contracts/schema.graphqls` | — |
| `POST /media` | Con JWT | `multipart/form-data` | 201 con `id`; 413 por tamaño; 415 por tipo |
| `GET /media/{id}` | Con JWT y dueño | — | 200; 404 si no existe o es ajena |
| `GET /actuator/health` | Pública, sin detalles | — | 200 |
| Cualquier otra | Denegada | — | — |

Tokens: `accessToken`, `accessExpiresAt`, `refreshToken`. Los errores REST usan `application/problem+json` con un código estable, y la app pone el texto en español.

### Seguridad

- Sin sesión de servidor; `oauth2ResourceServer` con JWT ES256 de 15 minutos y `sub`, `iss`, `aud`, `iat`, `exp`, `jti`.
- Token de renovación aleatorio de 30 días, que cambia en cada uso. Repetir el inmediatamente anterior dentro de 30 s entrega un par nuevo y anula el que no llegó; cualquier otra reutilización revoca la familia (RF-01.7).
- Contraseñas con Argon2id.
- Toda consulta filtra por `userId`. Un recurso ajeno responde igual que uno inexistente.
- Límite de intentos en `/auth/*` por IP y por cuenta, en memoria mientras haya una sola instancia. Los valores son configurables.
- GraphQL: profundidad máxima 8 y complejidad limitada. Sin GraphiQL ni introspección en producción.
- Al cerrar sesión sin internet, la app guarda el token en `flutter_secure_storage`, solo para revocarlo al reconectar.
- CORS cerrado.
- Secretos por variables de entorno. La clave de IA es `MISMETAS_AI_API_KEY`. El repositorio solo contiene `.env.example`.

### Procesos diarios

1. Eliminar metas con más de 30 días borradas, con registros y foto; anotarlas en `purged_goals` y aumentar la revisión.
2. Eliminar fotos sin meta después de 24 horas.
3. Eliminar `applied_operations` de más de 90 días y sesiones vencidas.

### IA

- `GoalCoachPort` define `suggest` e `improve`. `MISMETAS_AI_PROVIDER` elige el adaptador: `off` (por defecto, la IA responde `AI_UNAVAILABLE`), `fake`, con respuestas fijas para pruebas y desarrollo, o `claude`.
- Respuesta con esquema JSON, validada antes del dominio. Si no es válida, un reintento, dentro del límite total (S-22). Un fallo del proveedor no se reintenta.
- El texto de la persona se envía como datos, separado de las instrucciones. No se envían correo, fotos ni historial.
- Deseos peligrosos: sin metas y con `supportMessage` (RF-09.5). El modelo solo avisa; el mensaje es un texto fijo del servidor. Si el modelo se niega a responder, se trata igual.
- Límite diario con descuento atómico; si el proveedor falla, se devuelve la consulta.

## Sincronización

1. La app guarda el cambio y una operación pendiente en la misma transacción de Drift.
2. Con conexión, envía las operaciones en orden, cada una con su `operationId`.
3. Dentro de una transacción, el servidor bloquea la fila del usuario, comprueba si ya aplicó la operación, escribe y aumenta `sync_revision`. Ese número se copia al registro cambiado.
4. Si la operación ya estaba aplicada, no la repite: devuelve el estado actual de la meta, el registro o los avisos a partir del id guardado (P-07).
5. La app pide `changes` desde su última revisión hasta que `hasMore` sea falso. Guarda cada página y su `nextRevision` en la misma transacción.
6. La pantalla cambia sola, porque observa Drift.

| Caso | Regla |
| --- | --- |
| Registros diarios y avisos | Gana la última operación recibida |
| Metas | Se envían los campos cambiados y `baseRevision` |
| Conflicto en meta | El servidor devuelve `CONFLICT` con la meta actual; la app vuelve a aplicar sus campos y reintenta una vez |
| Cambios recibidos con ediciones locales pendientes | Se guardan sin perder los campos pendientes |
| Error de validación | No se reintenta solo; la persona decide (S-31) |
| Fallo de red | Reintento a los 2, 8, 30 y 120 s, y después al abrir la app, recuperar la conexión o guardar otro cambio |

## App

### Reglas

- `domain` es Dart puro. Los casos de uso se registran desde módulos de `app/`, sin anotaciones de `injectable` en el dominio.
- BLoC → caso de uso → repositorio abstracto. Los repositorios devuelven `Result<T, Failure>`.
- Estados `sealed`: cargando, listo, vacío y error.
- BLoC como `factory`; base, red y repositorios como `lazySingleton`.
- Varias peticiones con token vencido comparten una sola renovación, también entre `dio` y GraphQL.
- Copia de seguridad automática de Android desactivada, para no sacar tokens ni datos del teléfono.
- HTTP sin cifrar solo en la compilación de desarrollo.

### BLoC

| BLoC | Eventos principales | Estado |
| --- | --- | --- |
| `AuthBloc` | Iniciar, registrar, sesión vencida, salir | Con sesión, sin sesión |
| `TodayBloc` | Abrir fecha, marcar, versión mínima, cambio de día | Metas agrupadas y progreso |
| `GoalFormBloc` | Cambiar campo, elegir foto, guardar | Formulario, errores y guardado |
| `CoachBloc` | Pedir propuestas, mejorar, aceptar | Propuestas, límite y error |
| `RemindersBloc` | Cambiar hora, activar, pedir permiso | Horarios y permiso |
| `SyncCubit` | Conexión, sincronizar | Al día, pendiente o con error |

### Avisos

- El teléfono programa los próximos 14 días y los renueva al abrir la app o cambiar una meta. Desde el día 15 queda un aviso diario general (RF-06.9). Es una repetición cada 24 h que empieza ese día: la repetición por hora del paquete empezaría hoy y duplicaría los avisos.
- Al completar todo, se cancela solo el aviso nocturno de hoy; si se desmarca antes de esa hora, se programa otra vez.
- Se reprograman si cambia la hora, la zona horaria o la versión de la app, y al reiniciar.
- Alarma inexacta por defecto: el aviso puede llegar con retraso, más aún con ahorro de batería. «Hora exacta» pide el permiso especial (RF-06.7).
- El texto dice cuántas metas hay, no cuáles, salvo que la persona lo active (RF-06.8). Ambas preferencias se guardan solo en el teléfono.

### Diseño

El sol sube detrás de las montañas a medida que se cumplen las metas del día.

| Elemento | Claro | Oscuro |
| --- | --- | --- |
| Fondo | `#FFFFFF` | `#2A1230` |
| Texto | `#3A1440` | `#FFEEDD` |
| Texto secundario | `#75557A` | `#D3B3CF` |
| Cielo | `#FFC83D` | `#5B2263` |
| Montaña lejana | `#F58A4B` | `#8F2F68` |
| Montaña cercana | `#D93A5E` | `#C4365C` |
| Acción | `#B8234A` | `#FF8FA6` |

- Baloo 2 para títulos y Nunito para el resto, incluidas en la app. Título 34, meta 19, texto 17, mínimo 13.
- Espacios múltiplos de 4, margen lateral 18, zonas táctiles de 48 o más.
- 150 ms al marcar y 800 ms para el sol; se apaga si el teléfono reduce animaciones.
- Vibración suave al marcar y algo mayor al completar el día.
- Ningún estado se comunica solo con color. Límites de contraste en S-25.

## Pruebas

| Parte | Tipo | Herramienta |
| --- | --- | --- |
| Servidor | Dominio y casos de uso, sin Spring | JUnit |
| Servidor | Integración con PostgreSQL real | Testcontainers |
| Servidor | Contrato | `GraphQlTester` |
| Servidor | Seguridad: sin token, vencido, ajeno, reutilizado | Spring Security Test |
| Servidor | Arquitectura | ArchUnit |
| App | Racha, rescate, horarios y conflictos | `flutter_test` |
| App | Cada BLoC | `bloc_test` |
| App | Repositorios | Drift en memoria |
| App | Hoy en claro, oscuro y texto al 200 % | Imágenes de referencia |
| App | Dos teléfonos simulados contra el servidor real, con cortes al azar | `flutter test test_servidor` |

## Integración y entrega continuas

| Flujo | Cuándo | Qué hace |
| --- | --- | --- |
| CI | Cada pull request y cada cambio en `main` | Servidor y app en paralelo: formato, análisis, pruebas, cobertura y compilación. Aparte, dos teléfonos simulados contra el servidor real |
| CD | Cambio en `main`, solo si la CI pasa | Publica `mis-metas-backend` en Docker Hub con la etiqueta del commit y `latest`; sube el APK como archivo de la ejecución |

- Credenciales en los secretos de GitHub: `DOCKERHUB_USERNAME` y `DOCKERHUB_TOKEN`, un token de acceso limitado y no la contraseña.
- La imagen se ejecuta sin usuario root y no contiene secretos.
- El APK de CD usa la firma de depuración. La firma de publicación se decide antes de publicar en Google Play.

## Riesgos

| Riesgo | Respuesta |
| --- | --- |
| Paquetes aún no compatibles con Flutter 3.50 y `material_ui` | T001 lo comprueba antes de crear nada |
| Fabricantes que detienen avisos en segundo plano | Prueba en un teléfono real en la Fase 5 y explicación en Ajustes |
| Teléfono real contra servidor local | `adb reverse` por USB; servidor publicado desde la Fase 5 |
| Imágenes de referencia distintas entre Windows y CI | Generarlas y compararlas en un solo sistema |

## Revisión contra la constitución

| Regla | Estado |
| --- | --- |
| 1, 9 | Cumple: P-06 y P-09 dieron requisito a lo que faltaba y quitaron el resto |
| 2 | Cumple; ArchUnit la vigila en el servidor y T004 define la comprobación equivalente en la app |
| 3 | Cumple: marcar, crear y editar son locales. Registro, borrado de cuenta e IA necesitan internet |
| 4, 5, 6 | Cumple por diseño |
| 7 | Cumple con S-07 |
| 8, 10 | Se comprueba en cada fase |
