# Mis metas: especificación SDD para Claude Code

25 dic 2026 · @Elvis David

## Cómo usarlo con Claude Code

Guarda este documento como `docs/especificacion.md` en una carpeta vacía, abre Claude Code en ella y pega este mensaje:

```text
Lee docs/especificacion.md completo. Trabajaremos con Spec-Driven Development.
1. Crea CLAUDE.md con la constitución, los comandos del proyecto y la estructura de carpetas.
2. Crea specs/001-version-1/ con spec.md, plan.md, data-model.md, contracts/schema.graphqls y tasks.md, a partir del documento.
3. Haz una lista de contradicciones o dudas y espera mi respuesta. No escribas código todavía.
4. Cuando yo apruebe, haz una fase de tasks.md a la vez. Escribe primero las pruebas.
5. Al final de cada fase, ejecuta todas las pruebas, marca las tareas, resume lo hecho y espera mi aprobación.
No construyas nada de las versiones 2, 3 o 4.
```

**Opcional:** [GitHub Spec Kit](https://github.github.com/spec-kit/index.html) automatiza el mismo proceso. Se instala con `uv tool install specify-cli` y se inicia con `specify init mis-metas --integration claude`. Sus pasos corresponden a estas secciones:

| Paso de SDD | Sección de este documento | Archivo que resulta |
| --- | --- | --- |
| Constitución | Constitución del proyecto | `constitution.md` |
| Especificar | Producto y Requisitos de la versión 1 | `spec.md` |
| Planificar | Plan técnico, Backend y App Flutter | `plan.md`, `data-model.md`, `contracts/` |
| Dividir en tareas | Tareas de la versión 1 | `tasks.md` |
| Implementar | Una fase por vez | Código y pruebas |

## Constitución del proyecto

Estas reglas mandan sobre cualquier otra parte del documento. Si una tarea obliga a romper una, Claude Code se detiene y pregunta.

1. **La especificación va primero.** No se escribe código sin un requisito `RF` o `RNF` que lo pida. Si cambia el comportamiento, primero cambia la especificación.
2. **Las dependencias apuntan hacia el dominio.** El dominio no importa Spring, JPA, GraphQL, Flutter, Drift ni ningún otro framework.
3. **La app funciona sin internet.** Toda acción diaria se guarda primero en el teléfono y después se sincroniza.
4. **Cada persona ve solo sus datos.** Todo caso de uso recibe el `userId` del token, nunca de un parámetro enviado por la app.
5. **Los secretos viven en el servidor.** Ni la clave de la IA ni ninguna credencial va dentro de la app o del repositorio.
6. **La IA propone y la persona decide.** Ninguna respuesta de la IA se guarda sin que la persona la acepte.
7. **Nunca se regaña.** Los textos son breves, amables y en español. Fallar un día no se muestra como fracaso.
8. **Pruebas antes de cerrar.** Una tarea termina cuando pasan sus pruebas, el análisis estático y sus criterios de aceptación.
9. **Simplicidad.** No se agregan librerías, capas ni funciones de versiones futuras sin un requisito actual.
10. **Cambios pequeños.** Un commit por tarea, con el identificador de la tarea en el mensaje.

## Producto

**Mis metas** ayuda a una persona a recordar y cumplir sus metas todos los días. El uso normal debe tomar unos 10 segundos: abrir, marcar y cerrar.

**Problema:** la persona se propone metas, pero se le olvidan durante el día.

**Respuesta:** avisos en el teléfono, metas unidas a rutinas y una versión mínima para los días difíciles.

### Alcance de la versión 1

- Cuenta con correo y contraseña
- Guía de inicio con 3 preguntas
- Pantalla Hoy, con metas por momento del día
- Crear, editar, borrar y recuperar metas
- Rutina, porqué, foto y versión mínima de cada meta
- Racha y últimos 7 días
- Avisos de la mañana y de la noche
- IA para crear metas y mejorarlas
- Uso sin internet y sincronización

### Fuera de la versión 1

Planta, logros, retos, premios, áreas, metas grandes, notas, chat con IA, voz, widget y metas compartidas. Están en «Versiones siguientes».

### Vocabulario

| Término | En código | Significado |
| --- | --- | --- |
| Meta | `Goal` | Acción que la persona quiere repetir |
| Registro | `CheckIn` | Resultado de una meta en una fecha |
| Momento | `DayPart` | Mañana, tarde, noche o cualquier momento |
| Rutina | `cue` | Hecho que recuerda la meta: «después del desayuno» |
| Porqué | `why` | Razón personal para cumplirla |
| Versión mínima | `minimalVersion` | Forma más fácil: «leer 1 página» |
| Racha | `streak` | Días programados cumplidos seguidos |
| Rescate | `needsRescue` | Meta con 2 días programados seguidos sin cumplir |

## Requisitos de la versión 1

Cada requisito tiene criterios que se pueden probar. Las pruebas llevan el identificador del requisito en su nombre.

### RF-01 Cuenta y sesión

Como persona, quiero una cuenta para no perder mis metas si cambio de teléfono.

- Cuando la persona se registra con un correo válido y una contraseña de 10 o más caracteres, el sistema crea la cuenta e inicia la sesión.
- Si el correo o la contraseña son incorrectos, el mensaje es el mismo en ambos casos.
- Cuando vence el token de acceso, la app lo renueva sin interrumpir a la persona.
- Si la renovación es rechazada, la app pide iniciar sesión y conserva los cambios sin sincronizar.
- Al cerrar sesión, se revoca la sesión y se borran los datos locales. Si hay cambios pendientes, la app avisa antes.
- La persona puede borrar su cuenta, sus metas y sus fotos desde Ajustes.

### RF-02 Guía de inicio

Como persona nueva, quiero empezar rápido sin aprender a usar la app.

- La primera vez, la app pregunta qué quiere lograr, por qué y en qué momento tiene tiempo.
- Al terminar, propone de 1 a 3 metas que se pueden editar, aceptar o rechazar.
- Sin internet o sin IA, ofrece plantillas locales en lugar de propuestas.
- La guía se puede saltar en cualquier paso.

### RF-03 Crear y editar metas

- El texto es obligatorio y admite hasta 120 caracteres.
- Se elige al menos un día de la semana. Por defecto están los siete.
- Momento, rutina, porqué, versión mínima y foto son opcionales y aparecen en «Más detalles».
- Si un día llega a 6 metas o más, la app sugiere empezar con menos, pero permite guardar.
- Cambiar los días de una meta no modifica los registros anteriores.

### RF-04 Pantalla Hoy

- Muestra las metas programadas para la fecha local, agrupadas por momento.
- Un toque marca o desmarca. La respuesta visual aparece en menos de 100 ms, con o sin internet.
- Al mantener presionada una meta, se puede registrar la versión mínima.
- Las metas en rescate aparecen primero, con el texto «Retomémosla hoy».
- Se pueden corregir los 6 días anteriores, pero no marcar días futuros.
- A medianoche, hora local, la lista pasa al nuevo día.

### RF-05 Racha

- Solo cuentan los días en que la meta estaba programada.
- Cumplir la versión mínima cuenta igual que cumplir la meta.
- El día de hoy sin marcar no rompe la racha.
- Un día programado anterior sin marcar termina la racha.
- Un cambio de días programados se aplica desde la fecha del cambio.

**Ejemplo:** una meta es lunes, miércoles y viernes. Si se cumplió lunes y miércoles y hoy es viernes sin marcar, la racha es 2.

### RF-06 Avisos

- Hay un aviso de mañana y otro de noche, a las 7:40 y 20:40 por defecto. Cada uno se puede cambiar o apagar.
- La app explica para qué sirven los avisos antes de pedir el permiso.
- El aviso de noche no aparece si todas las metas del día están cumplidas.
- Los avisos funcionan sin internet y siguen activos después de reiniciar el teléfono.
- Tocar un aviso abre la pantalla Hoy.
- Si el permiso fue rechazado, la app funciona igual y Ajustes explica cómo activarlo.

### RF-07 Fotos

- La persona elige una foto de la galería o la toma con la cámara.
- La app la reduce a 1600 px por lado y elimina la ubicación y los demás metadatos.
- El servidor acepta JPEG, PNG y WebP de hasta 5 MB y comprueba el contenido real del archivo.
- Sin internet, la foto se ve de inmediato y se sube después.
- Nadie más puede abrir la foto, aunque conozca su dirección.

### RF-08 Borrar y recuperar

- Al borrar una meta, aparece «Deshacer» durante 8 segundos.
- La meta queda en «Borradas» durante 30 días, con su historial.
- Después de 30 días, el servidor elimina la meta, sus registros y su foto.

### RF-09 IA para crear metas

- La persona escribe un deseo, como «quiero aprender inglés», y recibe de 1 a 3 metas diarias concretas.
- Cada propuesta trae texto, días, momento, rutina y versión mínima.
- Nada se guarda hasta tocar «Agregar».
- Si la IA falla o tarda más de 20 segundos, se ofrece reintentar o escribir la meta a mano.

### RF-10 IA para mejorar una meta

- Desde el formulario, «Mejorar con IA» propone una versión más concreta y muestra la original al lado.
- La persona elige usarla o conservar la original.
- Hay un límite de 20 consultas de IA por persona al día, configurable en el servidor.

### RF-11 Regreso después de faltar

- Si la persona vuelve después de 3 días o más, ve «Qué bueno verte. Empecemos con una» y una sola meta sugerida.
- Nunca se muestra una lista de días fallados al abrir la app.

### RF-12 Sincronización

- Todo lo hecho sin internet se envía al volver la conexión, sin duplicados.
- Un cambio en un teléfono aparece en otro al abrir la app con internet.
- Un indicador discreto muestra si hay cambios pendientes.

### Requisitos no funcionales

| ID | Requisito | Cómo se comprueba |
| --- | --- | --- |
| RNF-01 | La pantalla Hoy abre en menos de 2 s en un Android de gama media | Medición en modo profile |
| RNF-02 | Las consultas GraphQL sin IA responden en menos de 300 ms en el percentil 95 | Prueba de carga con 50 usuarios |
| RNF-03 | Contraste WCAG AA, lector de pantalla y texto al 200 % | Pruebas de accesibilidad y revisión manual |
| RNF-04 | Dominio con al menos 90 % de cobertura | Reporte de cobertura en CI |
| RNF-05 | Ningún registro contiene contraseñas, tokens, textos de metas ni correos | Prueba automática y revisión |
| RNF-06 | Android 8 o superior, si la versión de Flutter lo permite. No se compila para iOS | Compilación en CI |
| RNF-07 | Textos en archivos de idioma, con español por defecto | Sin textos fijos en los widgets |

## Plan técnico

El proyecto vive en un solo repositorio, con la app, el servidor y las especificaciones juntos. Drift es la fuente de verdad de la interfaz; PostgreSQL es la copia compartida entre teléfonos.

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

Las pantallas y los adaptadores conocen el dominio, pero el dominio no conoce a ninguno. Por eso se puede cambiar la base de datos, el almacenamiento o la IA sin tocar las reglas.

### Tecnologías

| Parte | Elección | Motivo |
| --- | --- | --- |
| App | Flutter 3.50 estable y Dart 3.14 | [Versión estable de noviembre de 2026](https://docs.flutter.dev/release/whats-new.md) |
| Componentes | Paquete `material_ui` | La Material incluida en Flutter quedó obsoleta en 3.50 |
| Servidor | Spring Boot 4.2.x y Java 25 | [4.2.0 salió el 19 de noviembre de 2026](https://spring.io/blog/2026/11/19/spring-boot-4-2-0-available-now/) |
| API | Spring for GraphQL | Un contrato tipado para la app y el servidor |
| Base de datos | PostgreSQL 18 y Flyway | Datos relacionales y migraciones revisables |
| Archivos | Disco en desarrollo y S3 compatible en producción | El mismo puerto con dos adaptadores |
| IA | API de Claude, llamada desde el servidor | La clave nunca llega al teléfono |

En la primera tarea, Claude Code confirma que estas versiones son compatibles entre sí y las fija. Si alguna no lo es, propone la alternativa antes de continuar.

### Estructura del repositorio

```text
mis-metas/
├── CLAUDE.md
├── docker-compose.yml          PostgreSQL y S3 local
├── docs/especificacion.md
├── specs/001-version-1/        spec, plan, data-model, tasks, contracts
├── backend/                    Spring Boot
└── app/                        Flutter
```

### Modelo de datos

| Tabla | Campos principales | Reglas |
| --- | --- | --- |
| `users` | id, email, password_hash, time_zone, sync_revision | Correo único sin distinguir mayúsculas |
| `refresh_sessions` | id, user_id, family_id, token_hash, expires_at, revoked_at | Solo se guarda el hash del token |
| `goals` | id, user_id, text, day_part, cue, why, minimal_version, photo_id, position, created_on, deleted_at, revision | Texto de 1 a 120 caracteres |
| `goal_schedules` | goal_id, effective_from, days_mask | Conserva los días anteriores cuando cambian |
| `check_ins` | id, goal_id, user_id, local_date, status, revision | Única por `goal_id` y `local_date` |
| `reminder_settings` | user_id, morning_time, morning_enabled, evening_time, evening_enabled, revision | Una fila por persona |
| `media_files` | id, user_id, storage_key, mime_type, size_bytes | La clave de archivo la genera el servidor |
| `ai_usage` | user_id, usage_date, request_count | Controla el límite diario |

- Los identificadores son UUIDv7. La app crea los de metas y registros para poder trabajar sin internet.
- `status` admite `DONE`, `MINIMAL` y `NONE`. Desmarcar guarda `NONE`, para que el cambio también se sincronice.
- Las fechas de registro son fechas locales (`2026-12-25`), nunca instantes en UTC.

### Sincronización

1. La app guarda el cambio y una operación pendiente en la misma transacción de Drift.
2. Al haber conexión, envía las operaciones en orden, cada una con su `operationId`.
3. El servidor ignora las operaciones que ya aplicó y devuelve su resultado anterior.
4. En cada escritura, el servidor bloquea la fila del usuario y aumenta `sync_revision`. Ese número se copia al registro cambiado.
5. La app pide los cambios posteriores a su última revisión, incluidos los borrados.
6. La app actualiza Drift, y la pantalla cambia sola porque observa la base local.

**Conflictos:** en los registros diarios gana la última operación recibida. En las metas, la app envía solo los campos cambiados y la revisión de origen. Si hay conflicto, vuelve a aplicar esos campos sobre la versión del servidor y reintenta una vez.

**Reintentos:** 2, 8, 30 y 120 segundos, y después al abrir la app o recuperar la conexión. Un error de validación no se reintenta: se muestra a la persona.

Las operaciones aplicadas se guardan en la tabla `applied_operations` (`operation_id`, `user_id`, resultado, fecha), con limpieza a los 90 días.

## Backend: Spring Boot

El servidor combina arquitectura hexagonal y Clean Architecture: los casos de uso están en el centro y todo lo externo entra o sale por un puerto. Se organiza por módulo de negocio.

### Paquetes

```text
com.mismetas
├── goal/
│   ├── domain/                 Goal, Schedule, CheckIn, StreakCalculator
│   ├── application/
│   │   ├── port/in/            CreateGoalUseCase, RecordCheckInUseCase
│   │   ├── port/out/           GoalRepositoryPort, CheckInRepositoryPort
│   │   └── service/            Implementación de los casos de uso
│   └── adapter/
│       ├── in/graphql/         Controladores y mappers
│       └── out/persistence/    Entidades JPA, repositorios y mappers
├── auth/                       Cuentas, tokens y sesiones
├── media/                      Subida, lectura y borrado de fotos
├── ai/                         Propuestas y límite diario
├── reminder/                   Horarios de avisos
├── sync/                       Operaciones y revisiones
└── shared/                     Seguridad, errores, reloj y configuración
```

### Reglas de las capas

- `domain` usa solo Java. No tiene anotaciones de Spring ni de JPA.
- `application` depende de `domain` y de sus puertos. Las transacciones se aplican aquí.
- `adapter` depende de `application`. Un adaptador nunca llama a otro.
- Las entidades JPA y los tipos GraphQL no salen de su adaptador; se convierten con mappers.
- La hora se obtiene de un puerto `ClockPort`, para poder probar medianoche y zonas horarias.
- Pruebas de ArchUnit hacen fallar la compilación si se rompe una de estas reglas.

### Rutas y protección

| Ruta | Acceso | Uso |
| --- | --- | --- |
| `POST /auth/register` | Pública, con límite de intentos | Crear cuenta |
| `POST /auth/login` | Pública, con límite de intentos | Iniciar sesión |
| `POST /auth/refresh` | Pública, exige token de renovación | Renovar la sesión |
| `POST /auth/logout` | Con JWT | Cerrar la sesión |
| `POST /graphql` | Con JWT | Metas, registros, IA y sincronización |
| `POST /media` | Con JWT | Subir una foto como `multipart/form-data` |
| `GET /media/{id}` | Con JWT y dueño de la foto | Ver una foto |
| `GET /actuator/health` | Pública, sin detalles | Estado del servidor |
| Cualquier otra | Denegada |  |

La autenticación usa REST para que `/graphql` quede protegido por completo. Las fotos usan REST porque Spring for GraphQL no incluye subida de archivos.

### Seguridad

- Spring Security funciona sin sesión de servidor y como `oauth2ResourceServer` con JWT.
- El token de acceso dura 15 minutos, se firma con ES256 y contiene `sub`, `iss`, `aud`, `iat`, `exp` y `jti`.
- El token de renovación es aleatorio, dura 30 días y cambia en cada uso.
- Si se reutiliza un token de renovación ya usado, se revoca toda su familia de sesiones.
- Las contraseñas se guardan con Argon2id.
- Todas las consultas filtran por `userId`. Un recurso ajeno responde igual que uno inexistente.
- Hay límite de intentos por IP y por cuenta en `/auth/*`.
- GraphQL limita la profundidad a 8 y la complejidad de cada consulta. GraphiQL y la introspección se apagan en producción.
- CORS queda cerrado; la app móvil no lo necesita.
- Las claves y contraseñas vienen de variables de entorno. La clave de IA se llama MISMETAS_AI_API_KEY, nunca ANTHROPIC_API_KEY, para que Claude Code no la use en lugar de la suscripción. El repositorio solo contiene `.env.example`.

### Contrato GraphQL

```graphql
scalar Date
scalar DateTime
scalar LocalTime

enum DayPart { MORNING AFTERNOON NIGHT ANYTIME }
enum Weekday { MON TUE WED THU FRI SAT SUN }
enum CheckInStatus { DONE MINIMAL NONE }

type Query {
  me: User!
  changes(sinceRevision: Int!, first: Int = 200): ChangeSet!
}

type Mutation {
  createGoal(operationId: ID!, input: CreateGoalInput!): GoalPayload!
  updateGoal(operationId: ID!, input: UpdateGoalInput!): GoalPayload!
  deleteGoal(operationId: ID!, id: ID!): GoalPayload!
  restoreGoal(operationId: ID!, id: ID!): GoalPayload!
  recordCheckIn(operationId: ID!, input: CheckInInput!): CheckInPayload!
  updateReminders(operationId: ID!, input: ReminderInput!): ReminderPayload!
  suggestGoals(input: SuggestGoalsInput!): SuggestionPayload!
  improveGoal(input: ImproveGoalInput!): SuggestionPayload!
  updateTimeZone(timeZone: String!): User!
  deleteAccount(password: String!): Boolean!
}

type User { id: ID! email: String! timeZone: String! }

type Goal {
  id: ID!
  text: String!
  dayPart: DayPart!
  cue: String
  why: String
  minimalVersion: String
  photoId: ID
  position: Int!
  schedules: [Schedule!]!
  createdOn: Date!
  deletedAt: DateTime
  revision: Int!
}

type Schedule { effectiveFrom: Date! days: [Weekday!]! }

type CheckIn {
  id: ID!
  goalId: ID!
  localDate: Date!
  status: CheckInStatus!
  revision: Int!
}

type Reminders {
  morningTime: LocalTime!
  morningEnabled: Boolean!
  eveningTime: LocalTime!
  eveningEnabled: Boolean!
  revision: Int!
}

type ChangeSet {
  goals: [Goal!]!
  checkIns: [CheckIn!]!
  reminders: Reminders
  purgedGoalIds: [ID!]!
  nextRevision: Int!
  hasMore: Boolean!
}

type GoalSuggestion {
  text: String!
  days: [Weekday!]!
  dayPart: DayPart!
  cue: String
  minimalVersion: String
}

enum ErrorCode { VALIDATION NOT_FOUND CONFLICT AI_LIMIT AI_UNAVAILABLE }
type UserError { code: ErrorCode! message: String! field: String }

type GoalPayload { goal: Goal errors: [UserError!]! }
type CheckInPayload { checkIn: CheckIn errors: [UserError!]! }
type ReminderPayload { reminders: Reminders errors: [UserError!]! }
type SuggestionPayload {
  suggestions: [GoalSuggestion!]!
  remainingToday: Int!
  errors: [UserError!]!
}

input CreateGoalInput {
  id: ID!
  text: String!
  days: [Weekday!]!
  effectiveFrom: Date!
  dayPart: DayPart = ANYTIME
  cue: String
  why: String
  minimalVersion: String
  photoId: ID
  position: Int!
}

input UpdateGoalInput {
  id: ID!
  baseRevision: Int!
  text: String
  days: [Weekday!]
  effectiveFrom: Date
  dayPart: DayPart
  cue: String
  why: String
  minimalVersion: String
  photoId: ID
  position: Int
}

input CheckInInput { id: ID! goalId: ID! localDate: Date! status: CheckInStatus! }
input ReminderInput {
  morningTime: LocalTime!
  morningEnabled: Boolean!
  eveningTime: LocalTime!
  eveningEnabled: Boolean!
}
input SuggestGoalsInput { wish: String! why: String availableAt: DayPart }
input ImproveGoalInput { text: String! why: String }
```

En `UpdateGoalInput`, un campo ausente no cambia y un campo `null` se borra. El servidor debe distinguir ambos casos.

### Archivos

- `FileStoragePort` tiene `save`, `open` y `delete`, con adaptadores `LocalDisk` y `S3`.
- El servidor detecta el tipo por el contenido, vuelve a codificar la imagen y crea una miniatura de 400 px.
- La clave es aleatoria y nunca usa el nombre original del archivo.
- Un proceso diario elimina las fotos sin meta después de 24 horas.

### IA

- `GoalCoachPort` define `suggest` e `improve`. El adaptador llama a la API de Claude; el modelo se elige por configuración.
- La respuesta sigue un esquema JSON y se valida antes de llegar al dominio. Si no es válida, se reintenta una vez.
- El texto de la persona se envía como datos, separado de las instrucciones.
- No se envían correo, fotos ni historial.
- Ante deseos peligrosos, como dejar de comer o hacerse daño, no propone metas. Muestra un mensaje de apoyo que sugiere hablar con alguien de confianza o un profesional.
- El límite diario se descuenta de forma atómica. Una falla del proveedor no descuenta.
- En pruebas y desarrollo hay un adaptador falso con respuestas fijas.

### Pruebas del backend

- Unitarias para dominio y casos de uso, sin iniciar Spring
- Integración con Testcontainers y PostgreSQL real
- GraphQL con `GraphQlTester`
- Seguridad: sin token, token vencido, recurso ajeno y token de renovación reutilizado
- Arquitectura con ArchUnit

## App: Flutter

La app usa Clean Architecture por función, con BLoC en la presentación y una base local que alimenta todas las pantallas.

### Carpetas

```text
app/lib/
├── main.dart
├── app/                        Tema, rutas, idioma e inyección
├── core/                       Red, base local, sincronización y errores
└── features/
    ├── auth/
    ├── onboarding/
    ├── today/
    ├── goals/
    │   ├── domain/             Entidades, repositorios abstractos, casos de uso
    │   ├── data/               Fuentes local y remota, DTO, repositorios
    │   └── presentation/       BLoC, páginas y widgets
    ├── reminders/
    ├── coach/                  IA
    └── settings/
```

### Paquetes

| Necesidad | Paquete |
| --- | --- |
| Estado | `flutter_bloc` y `equatable` |
| Inyección de dependencias | `get_it` e `injectable` |
| Base local | `drift` |
| Tokens | `flutter_secure_storage` |
| GraphQL | `graphql` y `graphql_codegen` |
| Autenticación y fotos por REST | `dio` |
| Rutas | `go_router` |
| Avisos locales | `flutter_local_notifications` y `timezone` |
| Elegir y reducir fotos | `image_picker` y `flutter_image_compress` |
| Pruebas | `bloc_test`, `mocktail` e `integration_test` |

Antes de instalar cada paquete, Claude Code comprueba que siga mantenido y sea compatible con Flutter 3.50 y `material_ui`.

### Reglas de la app

- `domain` es Dart puro. No importa Flutter, Drift ni GraphQL.
- Un BLoC llama a casos de uso, nunca a un repositorio ni a una fuente de datos.
- Los estados son clases `sealed`: cargando, listo, vacío y error. La interfaz trata todos con `switch`.
- Los repositorios devuelven `Result<T, Failure>`; no lanzan excepciones hacia la presentación.
- El caché de GraphQL queda apagado, porque Drift ya es la fuente de la interfaz.
- Varias peticiones con token vencido comparten una sola renovación.
- Los BLoC se registran como `factory`; la base, la red y los repositorios, como `lazySingleton`.

### BLoC principales

| BLoC | Eventos principales | Estado que entrega |
| --- | --- | --- |
| `AuthBloc` | Iniciar, registrar, sesión vencida, salir | Con sesión, sin sesión |
| `TodayBloc` | Abrir fecha, marcar, versión mínima, cambio de día | Metas agrupadas y progreso |
| `GoalFormBloc` | Cambiar campo, elegir foto, guardar | Formulario, errores y guardado |
| `CoachBloc` | Pedir propuestas, mejorar, aceptar | Propuestas, límite y error |
| `RemindersBloc` | Cambiar hora, activar, pedir permiso | Horarios y permiso |
| `SyncCubit` | Conexión, sincronizar | Al día, pendiente o con error |

### Avisos locales

- El teléfono programa los avisos; no dependen del servidor ni de internet.
- Se programan los próximos 14 días y se renuevan al abrir la app o cambiar una meta.
- Al completar todo, se cancela solo el aviso nocturno de hoy.
- Se vuelven a programar si cambian la hora, la zona horaria o la versión de la app.
- En Android se usa una alarma inexacta por defecto. En «Hora exacta» se explica y solicita el permiso especial.
- El texto del aviso dice cuántas metas hay, pero no las muestra en la pantalla bloqueada, salvo que la persona lo active.

### Diseño y experiencia

La imagen de la app es un amanecer: el sol sube detrás de las montañas a medida que se cumplen las metas.

| Elemento | Claro | Oscuro |
| --- | --- | --- |
| Fondo | `#FFFFFF` | `#2A1230` |
| Texto | `#3A1440` | `#FFEEDD` |
| Texto secundario | `#75557A` | `#D3B3CF` |
| Cielo | `#FFC83D` | `#5B2263` |
| Montaña lejana | `#F58A4B` | `#8F2F68` |
| Montaña cercana | `#D93A5E` | `#C4365C` |
| Acción | `#B8234A` | `#FF8FA6` |

- **Tipografía:** Baloo 2 para títulos y Nunito para el resto, incluidas en la app.
- **Tamaños:** título 34, meta 19, texto 17 y mínimo 13.
- **Espacios:** múltiplos de 4, margen lateral de 18 y zonas táctiles de 48 como mínimo.
- **Movimiento:** 150 ms al marcar y 800 ms para el sol. Se apaga si el teléfono reduce las animaciones.
- **Vibración:** suave al marcar y un poco mayor al completar el día.
- **Color:** ningún estado se comunica solo con color.

### Pantallas

| Pantalla | Contenido | Estados especiales |
| --- | --- | --- |
| Bienvenida | Ilustración, crear cuenta e iniciar sesión | Sin conexión |
| Guía de inicio | 3 preguntas y metas propuestas | Sin IA: plantillas |
| Hoy | Amanecer, 7 días, metas por momento y botón para agregar | Sin metas, todo cumplido, regreso |
| Formulario de meta | Texto, días, «Más detalles» y «Mejorar con IA» | Errores junto al campo |
| Detalle de meta | Foto, porqué, racha y últimos 30 días | Sin foto, sin historial |
| Ajustes | Avisos, tema, borradas, sesión y cuenta | Permiso rechazado |

### Textos de referencia

| Situación | Texto |
| --- | --- |
| Sin metas | «Todavía no tienes metas. Escribe la primera.» |
| Todo cumplido | «¡Cumpliste todo!» |
| Rescate | «Retomémosla hoy. ¿Probamos la versión corta?» |
| Sin internet | «Sin conexión. Tus cambios están guardados aquí.» |
| IA no disponible | «No pude ayudarte ahora. Puedes escribir la meta tú mismo.» |

### Pruebas de la app

- Unitarias para racha, rescate, horarios y conflictos
- `bloc_test` para cada BLoC
- Repositorios con Drift en memoria
- Imágenes de referencia de Hoy, en claro, oscuro y texto al 200 %
- Integración: crear una meta sin internet, marcarla, reconectar y verla en el servidor

## Tareas de la versión 1

Las fases se hacen en orden. Cada una termina con algo que se puede ejecutar y revisar.

### Fase 0: base del proyecto

- [ ] T001 Confirmar y fijar versiones compatibles de Flutter, Spring Boot, Java y paquetes
- [ ] T002 Crear repositorio, `CLAUDE.md`, `docker-compose.yml` y `.env.example`
- [ ] T003 Crear el backend con Flyway, estado de salud y pruebas de ArchUnit
- [ ] T004 Crear la app solo para Android, con tema, rutas, idioma e inyección de dependencias
- [ ] T005 Configurar CI: formato, análisis, pruebas y compilación

**Revisión:** un solo comando levanta los servicios, y la app abre una pantalla vacía.

### Fase 1: cuentas y seguridad (RF-01)

- [ ] T010 Probar y crear el dominio de usuario y sesión
- [ ] T011 Crear registro, inicio, renovación y cierre de sesión
- [ ] T012 Configurar Spring Security, JWT, rutas y límite de intentos
- [ ] T013 Crear pantallas de acceso, `AuthBloc` y guardado seguro de tokens
- [ ] T014 Crear borrado de cuenta en el servidor y en Ajustes

**Revisión:** pasan las pruebas de token vencido, reutilizado y ausente.

### Fase 2: metas en el servidor (RF-03, RF-05, RF-08)

- [ ] T020 Probar y crear `Goal`, `Schedule`, `CheckIn` y `StreakCalculator`
- [ ] T021 Crear casos de uso, puertos y persistencia
- [ ] T022 Crear el esquema GraphQL y sus controladores
- [ ] T023 Crear operaciones idempotentes, revisiones y `changes`
- [ ] T024 Crear la limpieza de metas borradas después de 30 días

**Revisión:** una persona no puede leer ni cambiar los datos de otra.

### Fase 3: uso diario en el teléfono (RF-03, RF-04, RF-05, RF-08, RF-11)

- [ ] T030 Crear tablas de Drift, casos de uso y cola de operaciones
- [ ] T031 Crear la pantalla Hoy con amanecer, 7 días y grupos
- [ ] T032 Crear formulario, detalle, borrar, deshacer y recuperar
- [ ] T033 Agregar versión mínima, rescate y mensaje de regreso
- [ ] T034 Comprobar accesibilidad, tema oscuro y estados vacíos

**Revisión:** todo funciona en modo avión.

### Fase 4: sincronización (RF-12)

- [ ] T040 Enviar operaciones pendientes con reintentos
- [ ] T041 Recibir cambios y resolver conflictos
- [ ] T042 Probar dos teléfonos con la misma cuenta y cortes de conexión

**Revisión:** no hay duplicados ni cambios perdidos en la prueba con dos teléfonos.

### Fase 5: avisos (RF-06)

- [ ] T050 Programar avisos de mañana y noche
- [ ] T051 Crear ajustes de hora, permiso y privacidad, y guardarlos en el servidor
- [ ] T052 Probar reinicio, cambio de zona horaria y metas completas

**Revisión:** los avisos llegan en un teléfono Android real, también con ahorro de batería.

### Fase 6: fotos (RF-07)

- [ ] T060 Crear `FileStoragePort` y los adaptadores de disco y S3
- [ ] T061 Crear rutas de subida y lectura protegidas
- [ ] T062 Elegir, reducir, mostrar y sincronizar fotos en la app

**Revisión:** se rechazan un archivo falso, uno grande y una foto ajena.

### Fase 7: IA y guía de inicio (RF-02, RF-09, RF-10)

- [ ] T070 Crear `GoalCoachPort`, adaptador falso y adaptador de Claude
- [ ] T071 Crear límite diario, validación y casos de seguridad
- [ ] T072 Crear propuestas y «Mejorar con IA» en la app
- [ ] T073 Crear la guía de inicio con plantillas de respaldo

**Revisión:** la app sigue siendo útil con la IA apagada.

### Fase 8: cierre

- [ ] T080 Medir los requisitos no funcionales y corregir fallas
- [ ] T081 Recorrer todos los criterios `RF` y anotar la prueba que cubre cada uno
- [ ] T082 Escribir la guía para ejecutar, desplegar y restaurar una copia de la base

**Revisión:** cada criterio de aceptación tiene una prueba o una comprobación manual registrada.

## Versiones siguientes

Esta lista conserva todas las ideas, pero no autoriza a programarlas. Cada versión tendrá su propia carpeta en `specs/` y sus propios requisitos.

### Versión 2: motivación

- Planta que crece, logros de 7, 30 y 100 días, y premios propios
- Retos de 21 o 30 días
- Calendario del mes, porcentaje, mejor racha e historial completo
- Día de descanso, «hoy no puedo» y «empezar de nuevo»
- Cantidades, temporizador, modo enfoque y sonido
- Metas importantes primero y frase para empezar el día
- Chat con IA, resumen semanal y orden del día según el tiempo disponible

### Versión 3: organización y reflexión

- Áreas de vida con colores, buscador y filtros
- Metas grandes con pasos y fecha final
- Metas de X veces por semana y hábitos para dejar
- Plantillas, pausa, subir poco a poco y límite de metas personalizado
- Nota del día, estado de ánimo, plan de mañana y revisión del mes
- Motivo al no cumplir, mejor hora y comparación entre meses
- Carta al yo del futuro, lista de «lo logré» y resumen del año
- Fechas especiales y tareas sueltas

### Versión 4: extras

- Widget en la pantalla de inicio
- Agregar metas con la voz
- Metas en pareja o con un amigo
- Colores a elección y copia de los datos

## Decisiones por confirmar

Claude Code usa la opción propuesta si no hay otra respuesta antes de la fase indicada.

| Decisión | Propuesta | Antes de |
| --- | --- | --- |
| Nombre del paquete | `com.mismetas` | Fase 0 |
| Teléfonos | Decidido: solo Android en la versión 1 | Fase 0 |
| Recuperar contraseña | Agregarla antes de publicar; necesita un servicio de correo | Fase 1 |
| Entrar con Google o Apple | No en la versión 1 | Fase 1 |
| Lugar para publicar el servidor | Desarrollo local hasta terminar la fase 4 | Fase 5 |
| Presupuesto de IA | 20 consultas por persona al día y un tope mensual en la cuenta de la API | Fase 7 |

Claude Code usa la suscripción Max. La IA dentro de la app usa la API, que se cobra aparte, aunque el plan Max incluye créditos mensuales de API que se activan en Claude Console.