# Modelo de datos: versión 2

**Estado:** propuesta, en espera de aprobación. Solo describe lo que se agrega a `specs/001-version-1/data-model.md`. Las decisiones `P-xx` y los supuestos `S-xx` están en `spec.md`.

## Reglas

- Siguen las reglas generales de la versión 1: UUIDv7, fechas locales, consultas por `user_id` y `revision` por cada escritura.
- Toda columna nueva admite nulo o tiene un valor por defecto. Así la imagen anterior del servidor puede volver a arrancar con la base nueva.
- Ninguna migración borra ni cambia de tipo una columna existente.
- Lo que se puede calcular no se guarda, salvo `account_gardens.purged_days`: sus registros ya no existen.

## Servidor: PostgreSQL

### Parte 2.0 · `V9__recuperar_contrasena.sql`

**`password_resets`** (una fila por cuenta: pedir otro código la reemplaza)

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `user_id` | uuid | Clave primaria, → `users`, borrado en cascada |
| `code_hash` | text | Argon2id. Nunca se guarda el código |
| `expires_at` | timestamptz | 15 minutos desde su creación |
| `failed_attempts` | smallint | 0 por defecto. Al llegar a 5 se borra la fila |

Al usarse se borra. La limpieza diaria quita las vencidas.

### Parte 2.1 · `V10__descansos_y_reinicios.sql`

| Tabla | Campo | Tipo | Reglas |
| --- | --- | --- | --- |
| `goals` | `restarted_on` | date | Nulo por defecto; no anterior a `created_on` |
| `check_ins` | `skipped` | boolean | Falso por defecto. Verdadero solo con `status = 'NONE'` |

**`rest_days`**

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `user_id` | uuid | Clave primaria junto con `local_date`, → `users`, borrado en cascada |
| `local_date` | date | Hasta mañana en la zona horaria más adelantada (S-05) |
| `resting` | boolean | Quitar el descanso guarda falso; no borra la fila |
| `revision` | integer | Índice por (`user_id`, `revision`) |

### Parte 2.2 · `V11__premios_y_retos.sql`

**`account_gardens`**

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `user_id` | uuid | Clave primaria, → `users`, borrado en cascada |
| `purged_days` | integer | Días cumplidos de metas eliminadas. Aumenta en la misma transacción que las elimina |
| `revision` | integer | La misma de esa eliminación |

**`challenges`**

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria, creada por la app |
| `goal_id` | uuid | → `goals`, borrado en cascada |
| `user_id` | uuid | → `users`, igual al dueño de la meta |
| `days` | smallint | 21 o 30 |
| `started_on` | date | |
| `ended_on` | date | Nulo mientras está activo |
| `ending` | text | `FINISHED`, `LEFT`; nulo junto con `ended_on` |
| `revision` | integer | Índice por (`user_id`, `revision`) |

Índice único por `goal_id` donde `ended_on` es nulo: un solo reto activo (RF-19.4).

**`rewards`**

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria, creada por la app |
| `goal_id` | uuid | → `goals`, borrado en cascada |
| `user_id` | uuid | → `users`, igual al dueño de la meta |
| `milestone` | smallint | 7, 30 o 100. Único junto con `goal_id` |
| `challenge_id` | uuid | → `challenges`, borrado en cascada. Único |
| `text` | text | De 1 a 120 caracteres; vacío si se quitó |
| `enjoyed_on` | date | Nulo si falta disfrutarlo |
| `removed` | boolean | Falso por defecto |
| `revision` | integer | Índice por (`user_id`, `revision`) |

Lleva `milestone` o `challenge_id`, exactamente uno.

### Parte 2.3 · `V12__cantidades_y_duracion.sql`

| Tabla | Campo | Tipo | Reglas |
| --- | --- | --- | --- |
| `goals` | `target` | smallint | Nulo, o de 2 a 999. Nulo si hay duración (S-67) |
| `goals` | `unit` | text | Opcional, hasta 20 caracteres. Solo con `target` |
| `goals` | `duration_minutes` | smallint | Nulo, o de 1 a 180 |
| `goals` | `important` | boolean | Falso por defecto |
| `check_ins` | `amount` | smallint | 0 por defecto, hasta 999 |
| `check_ins` | `target` | smallint | Copia de la cantidad de la meta en ese día (RF-20.6) |

### Parte 2.4

Sin tablas nuevas: usa `ai_usage`. El servidor no guarda el chat, los resúmenes ni el orden.

### `applied_operations`

`entity_type` admite además `REST_DAY` (V10), `REWARD` y `CHALLENGE` (V11). Un descanso no tiene id propio, así que `entity_id` es nulo y la fecha va en una columna nueva, `entity_date`.

## Teléfono: Drift

| Versión | Parte | Cambio |
| --- | --- | --- |
| 5 | 2.1 | `goals.restarted_on`, `check_ins.skipped`, tabla `rest_days` |
| 6 | 2.2 | Tablas `challenges`, `rewards` y `celebrations`; en `app_state`, `purgedDays` |
| 7 | 2.3 | Columnas de cantidad, duración e importante; en `app_state`, `timer` y `dailyPhrase` |
| 8 | 2.4 | Tabla `chat_messages`; en `app_state`, `coachAccepted` y `dayPlan` |

- **Cada actualización olvida la última revisión recibida**, para volver a descargarlo todo. La app 8 descarta los campos que no conoce; sin esto, lo hecho antes desde otro teléfono más nuevo no llegaría nunca. No toca los cambios pendientes de enviar.
- `celebrations` guarda meta y logro ya celebrados en ese teléfono (S-63). La versión 6 anota los logros previos y deja un solo mensaje (S-64).
- `timer` guarda meta, fecha, duración, inicio, tiempo acumulado y si está en pausa. Vive solo en el teléfono (RF-21.8).
- `chat_messages` y `dayPlan` se borran al cerrar sesión, como el resto de los datos locales (RF-01.5).

## Estados

**Registro de un día**

```text
sin marcar --sumar--> empezado (NONE, amount > 0) --llegar--> cumplido (DONE)
    ├── mínima ------> cumplido (MINIMAL)
    └── no puedo ----> no toca (NONE, skipped)
```

- Marcar o sumar quita `skipped`.
- Completar de una vez, también desde la app 8, deja `amount` en la cantidad del día. Desmarcar lo deja en 0.
- Si al restar baja de la cantidad, vuelve a «empezado».
- Una versión mínima se conserva al sumar, y pasa a `DONE` al llegar.

**Reto:** activo → terminado o dejado. No vuelve a abrirse.

## Valores calculados

Se calculan solo en la app, con todo el historial del teléfono.

- **Le toca:** un día programado que está cumplido, o que no es descanso ni «hoy no puedo» (RF-16.3, RF-16.7). Racha, rescate, porcentaje, avisos y «Tu mes» usan esta única regla.
- **Racha:** la de la versión 1 sobre los días que tocan, sin pasar de `restarted_on`.
- **Mejor racha:** la serie más larga de todo el historial, sin mirar los reinicios (S-74).
- **Porcentaje:** días cumplidos entre días que tocaban, sin hoy si falta marcarlo. Se redondea hacia abajo; sin días, no se muestra.
- **Días cumplidos de una meta:** sus registros `DONE` y `MINIMAL` (S-75). Deciden los logros.
- **Planta:** días cumplidos de todas las metas, también en «Borradas», más `purged_days`. Etapas: 0 semilla, 1 brote, 7 hojas, 21 tallo, 50 capullo, 100 flor; después, una flor más cada 50 días.
- **Avance de un reto:** días cumplidos desde `started_on`, hasta llegar a `days`.
