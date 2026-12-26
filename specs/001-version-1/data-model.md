# Modelo de datos: versión 1

**Estado:** avance en `tasks.md`. Lo marcado con ➕ no está en el documento de origen. Las decisiones `P-xx` y los supuestos `S-xx` están en `spec.md`.

## Reglas generales

- Los identificadores son UUIDv7. La app crea los de metas, registros y operaciones; el servidor, los demás.
- Las fechas de registro son fechas locales (`date`), nunca instantes en UTC. Los instantes usan `timestamptz`.
- Toda tabla con datos de una persona se consulta por `user_id`.
- `revision` copia el valor de `users.sync_revision` en el momento del cambio.

## Servidor: PostgreSQL

### `users`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria |
| `email` | text | Único sin distinguir mayúsculas, hasta 254 |
| `password_hash` | text | Argon2id. Nulo si la cuenta solo entra con Google |
| `google_subject` | text | Identificador de Google, único. Nulo si no se unió |
| `time_zone` | text | Zona IANA válida, como `America/La_Paz` |
| `sync_revision` | integer | Empieza en 0 y aumenta en cada escritura, con la fila bloqueada |

### `refresh_sessions`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria |
| `user_id` | uuid | → `users`, borrado en cascada |
| `family_id` | uuid | Agrupa las renovaciones de un mismo inicio de sesión |
| `token_hash` | text | Único. Nunca se guarda el token |
| `expires_at` | timestamptz | 30 días desde su creación |
| `rotated_at` ➕ | timestamptz | Momento en que se cambió por otro. Permite la tolerancia de 30 s |
| `replaced_by_id` ➕ | uuid | Sesión que la reemplazó. Solo se tolera si esa no se ha usado |
| `revoked_at` | timestamptz | Nulo si no se ha revocado |

### `goals`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria, creada por la app |
| `user_id` | uuid | → `users`, borrado en cascada |
| `text` | text | De 1 a 120 caracteres, sin contar espacios de los extremos |
| `day_part` | text | `MORNING`, `AFTERNOON`, `NIGHT`, `ANYTIME` |
| `cue` | text | Opcional, hasta 120 (S-08) |
| `why` | text | Opcional, hasta 300 (S-08) |
| `minimal_version` | text | Opcional, hasta 120 (S-08) |
| `photo_id` | uuid | Opcional, → `media_files`, del mismo dueño. |
| `created_on` | date | Fecha local de creación. Las listas se ordenan por `created_on` e `id` |
| `deleted_at` | timestamptz | Nulo si está activa |
| `revision` | integer | Índice por (`user_id`, `revision`) |

### `goal_schedules`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `goal_id` | uuid | → `goals`, borrado en cascada |
| `effective_from` | date | Clave primaria junto con `goal_id` |
| `days_mask` | smallint | De 0 a 127. Bit 0 = lunes … bit 6 = domingo |

- El horario de una fecha es el de mayor `effective_from` que no la supere.
- Dos cambios con la misma fecha dejan una sola fila: la última.
- Un cambio de horario aumenta `goals.revision`.
- `days_mask = 0` representa el tiempo en «Borradas» (RF-05.6). Lo escribe el servidor al recuperar la meta, junto con otra fila que retoma los días anteriores; la app hace lo mismo en local. La persona nunca puede elegirlo.

### `check_ins`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria, creada por la app |
| `goal_id` | uuid | → `goals`, borrado en cascada |
| `user_id` | uuid | → `users`, igual al dueño de la meta |
| `local_date` | date | Única junto con `goal_id`; no anterior a `created_on` |
| `status` | text | `DONE`, `MINIMAL`, `NONE` |
| `revision` | integer | Índice por (`user_id`, `revision`) |

Desmarcar guarda `NONE`; no se borra la fila. Si llega otro id para la misma meta y fecha, se actualiza la fila existente y se devuelve su id (S-13).

### `reminder_settings`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `user_id` | uuid | Clave primaria, → `users` |
| `morning_time` | time | 07:40 por defecto |
| `morning_enabled` | boolean | Verdadero por defecto |
| `evening_time` | time | 20:40 por defecto |
| `evening_enabled` | boolean | Verdadero por defecto |
| `revision` | integer | |

### `media_files`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria |
| `user_id` | uuid | → `users`; nulo si se borró la cuenta |
| `storage_key` | text | Aleatoria, creada por el servidor; nunca el nombre original |
| `mime_type` | text | Detectado por contenido |
| `size_bytes` | integer | |
| `created_at` ➕ | timestamptz | Necesario para eliminar fotos sin meta después de 24 horas |

Al borrar una cuenta, `user_id` queda nulo y la foto deja de verse en ese momento; la limpieza diaria borra el archivo.

### `ai_usage`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `user_id` | uuid | Clave primaria junto con `usage_date` |
| `usage_date` | date | En la zona horaria de la persona (S-24) |
| `request_count` | integer | Aumento atómico, solo si está por debajo del límite |

### `applied_operations`

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `operation_id` | uuid | Clave primaria junto con `user_id` |
| `user_id` | uuid | → `users`, borrado en cascada |
| `entity_type` | text | `GOAL`, `CHECK_IN`, `REMINDERS` |
| `entity_id` | uuid | Registro cambiado |
| `revision` | integer | Revisión que produjo |
| `applied_at` | timestamptz | Limpieza a los 90 días |

Nunca guarda textos de metas (P-07).

### `purged_goals` ➕

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `goal_id` | uuid | Clave primaria junto con `user_id` |
| `user_id` | uuid | → `users`, borrado en cascada |
| `revision` | integer | Índice por (`user_id`, `revision`) |

Alimenta `purgedGoalIds`. Solo guarda el id, sin textos (S-16).

## Relaciones

```text
users 1──n goals 1──n goal_schedules
  │          ├──n check_ins
  │          └──0..1 media_files
  ├──n refresh_sessions
  ├──1 reminder_settings
  ├──n ai_usage
  ├──n applied_operations
  └──n purged_goals
```

## Teléfono: Drift

| Tabla | Contenido |
| --- | --- |
| `goals`, `goal_schedules`, `check_ins`, `reminder_settings` | Igual que en el servidor, sin `user_id`: hay una sola cuenta por teléfono |
| `pending_operations` | `operation_id`, orden, tipo, datos y si fue rechazada. Las esperas no se guardan: al abrir la app siempre se intenta |
| `pending_photos` | Meta, archivo que falta subir y si el servidor lo rechazó |
| `app_state` | Cuenta dueña, última revisión recibida, última zona horaria enviada, última apertura, guía terminada, tema, «Hora exacta» y privacidad del aviso |

Los tokens van en `flutter_secure_storage`, nunca en Drift. Ahí queda también la revocación pendiente de un cierre de sesión sin internet.

## Estados

**Meta**

```text
activa --borrar--> borrada --recuperar (antes de 30 días)--> activa
                      └──── 30 días ────> eliminada (solo queda su id en purged_goals)
```

**Registro:** `NONE`, `DONE` y `MINIMAL` cambian libremente entre sí, en hoy y los 6 días anteriores.

**Operación pendiente**

```text
en cola --enviada--> aplicada (se quita)
   ├── fallo de red ------> en cola, con espera
   ├── CONFLICT ----------> se reaplica una vez con otro operationId
   └── VALIDATION --------> rechazada; la persona la reintenta o la descarta (S-31)
```

## Valores calculados

No se guardan. La racha y el rescate se calculan solo en la app (P-06).

- **Racha:** se recorre hacia atrás desde hoy, solo por días programados. `DONE` y `MINIMAL` suman. Hoy sin marcar se salta. El primer día programado anterior sin cumplir termina la cuenta.
- **Rescate:** los dos últimos días programados antes de hoy no se cumplieron, y hoy tampoco está marcado (S-01).
- **Progreso del día:** metas cumplidas entre metas programadas para la fecha.
