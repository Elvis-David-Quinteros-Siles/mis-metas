# Modelo de datos: versión 3

**Estado:** aprobado el 2026-12-31. Solo describe lo que se agrega a los modelos de las versiones 1 y 2. Las decisiones `P-xx` y los supuestos `S-xx` están en `spec.md`.

## Reglas

- Siguen las de la versión 2: columnas nuevas con nulo o valor por defecto, ninguna migración borra ni cambia de tipo, y lo que se puede calcular no se guarda.
- Toda tabla nueva lleva `user_id` (→ `users`, borrado en cascada), `revision` y un índice por (`user_id`, `revision`). No se repite en cada tabla.
- «Quitable» significa `removed boolean`, falso por defecto. Al quitar una fila se vacían sus textos y la fila queda, para que los demás teléfonos se enteren.
- Los textos vacíos solo se admiten en filas quitadas.

## Servidor: PostgreSQL

### Parte 3.0 · `V13__areas.sql`

| Tabla | Campo | Tipo | Reglas |
| --- | --- | --- | --- |
| `goals` | `area_id` | uuid | Nulo por defecto (S-106). Un área propia o una de las seis de la app |

**`areas`** · quitable · clave primaria (`user_id`, `id`)

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Creado por la app. Las seis áreas de la app tienen ids fijos, iguales para todas las cuentas |
| `name` | text | De 1 a 30 caracteres |
| `style` | smallint | De 0 a 11: color e ícono de la app |

Las seis áreas de la app solo tienen fila si la persona las cambió o las quitó. Así dos teléfonos no las crean dos veces. Quitar un área no reescribe sus metas: apuntar a un área quitada equivale a no tener. Sus ids van de `00000000-0000-7000-8000-000000000001` a `…006`.

**La pausa no agrega nada.** Es un `goal_schedules` con `days_mask = 0`, seguido de otro con los días que tenía la meta: el día siguiente al final o, sin fecha final, el `9999-12-31`. Así los días nunca se pierden y la app 13 los muestra bien. Reanudar es volver a poner esos días desde hoy.

### Parte 3.1 · `V14__ritmos.sql`

| Tabla | Campo | Tipo | Reglas |
| --- | --- | --- | --- |
| `goal_schedules` | `weekly_times` | smallint | Nulo, o de 1 a 6. Solo con `days_mask = 127`, para que la app 13 la entienda |
| `goals` | `quitting` | boolean | Falso por defecto. Si es verdadero, sin cantidad, duración ni versión mínima (RF-28.4) |
| `goals` | `ramp_to` | smallint | Valor final. Mayor que la cantidad o duración actual |
| `goals` | `ramp_by` | smallint | Aumento, desde 1 |
| `goals` | `ramp_since` | date | Desde cuándo se cuentan los 7 días. Cambia al subir, al bajar y con «Ahora no»; es mañana si hoy ya se cumplió |

Los tres campos `ramp_` van juntos o son nulos.

### Parte 3.2 · `V15__planes.sql`

**`projects`** · quitable

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Creado por la app. Clave primaria junto con `user_id`, como en `areas`: así un id ajeno no se distingue de uno nuevo |
| `name` | text | De 1 a 120 caracteres |
| `why` | text | Opcional, hasta 300 |
| `area_id` | uuid | Como en `goals` |
| `due_on` | date | Opcional |
| `finished_on` | date | Nulo mientras está en marcha |

**`project_steps`** · quitable

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Como en `projects` |
| `project_id` | uuid | → `projects`, del mismo dueño |
| `text` | text | De 1 a 120 caracteres |
| `position` | integer | Orden, con espacio entre uno y otro para mover un solo paso (S-134). Si dos coinciden, decide el `id` |
| `planned_on` | date | Opcional (RF-30.3) |
| `done_on` | date | Nulo si falta |

**`tasks`** · quitable

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Como en `projects` |
| `text` | text | De 1 a 120 caracteres |
| `planned_on` | date | Nulo: «Algún día» |
| `done_on` | date | Nulo si falta. A los 30 días, la limpieza la quita |

**`special_dates`** · quitable

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Como en `projects` |
| `name` | text | De 1 a 60 caracteres |
| `on_date` | date | |
| `yearly` | boolean | |
| `remind_before` | smallint | 0, 1 o 7 días. Nulo: sin recuerdo |

**`day_focus`** · clave primaria (`user_id`, `local_date`)

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `local_date` | date | |
| `item_ids` | uuid[] | Hasta 3 metas o tareas, en orden. Un id que ya no existe se ignora al mostrar |

### Parte 3.3 · `V16__reflexion.sql`

| Tabla | Campo | Tipo | Reglas |
| --- | --- | --- | --- |
| `check_ins` | `reason` | text | `NO_TIME`, `TIRED`, `HEALTH`, `FORGOT`, `OTHER`. Solo con `skipped` |
| `check_ins` | `reason_text` | text | Hasta 120. Solo con `OTHER` |
| `check_ins` | `done_hour` | smallint | De 0 a 23, hora local. Solo si está cumplido y se marcó ese mismo día (RF-33.2, S-120) |

**`day_notes`** · clave primaria (`user_id`, `local_date`)

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `local_date` | date | |
| `text` | text | Hasta 500. Vacío si no hay nota |
| `mood` | text | Nulo, `RADIANT`, `HAPPY`, `CALM`, `TIRED` o `TOUGH` |

Borrarla deja el texto vacío y el ánimo nulo.

**`month_reviews`** · clave primaria (`user_id`, `month`)

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `month` | date | Primer día del mes |
| `helped`, `change` | text | Hasta 500 cada uno; pueden estar vacíos |

### Parte 3.4 · `V17__recuerdos.sql`

**`letters`** · quitable

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria, creada por la app |
| `text` | text | De 1 a 2000 caracteres |
| `written_on` | date | |
| `open_on` | date | De 7 días a 5 años después de `written_on` |
| `opened_on` | date | Nulo si sigue cerrada; no anterior a `open_on` |

**`wins`** · quitable

| Campo | Tipo | Reglas |
| --- | --- | --- |
| `id` | uuid | Clave primaria, creada por la app |
| `text` | text | De 1 a 200 caracteres |
| `on_date` | date | No futura |

Las metas grandes terminadas no se copian aquí: «Lo logré» las reúne al mostrarse.

### `applied_operations`

`entity_type` admite además `AREA` (V13), `PROJECT`, `PROJECT_STEP`, `TASK`, `SPECIAL_DATE`, `DAY_FOCUS` (V15), `DAY_NOTE`, `MONTH_REVIEW` (V16), `LETTER` y `WIN` (V17). La elección del día, la nota y la revisión se reconocen por `entity_date`, como un descanso.

## Teléfono: Drift

| Versión | Parte | Cambio |
| --- | --- | --- |
| 9 | 3.0 | `goals.area_id`, tabla `areas`; en `app_state`, `goalLimit` |
| 10 | 3.1 | `goal_schedules.weekly_times`; en `goals`, `quitting` y los tres `ramp_` |
| 11 | 3.2 | Tablas `projects`, `project_steps`, `tasks`, `special_dates` y `day_focus` |
| 12 | 3.3 | Columnas de motivo y hora; tablas `day_notes`, `note_conflicts` y `month_reviews`; en `app_state`, `reviewOffered` |
| 13 | 3.4 | Tablas `letters` y `wins`; en `app_state`, `yearOffered` |

- Cada actualización olvida la última revisión recibida, para volver a descargarlo todo, y no toca los cambios sin enviar.
- `note_conflicts` guarda la nota de este teléfono hasta que la persona elige (S-110). No se sincroniza.
- `goalLimit`, `reviewOffered` y `yearOffered` viven solo en el teléfono.
- Todo se borra al cerrar sesión, como los demás datos locales (RF-01.5).

## Estados

**Meta:** activa ⇄ en pausa; ambas → «Borradas». Está en pausa si no está borrada y su horario de hoy no tiene días.

**Tarea y paso:** sin hacer ⇄ hecho. Sin hacer y con fecha pasada se muestra hoy; la fecha guardada no cambia.

**Meta grande:** en marcha ⇄ terminada. Agregar un paso a una terminada la vuelve a poner en marcha.

**Carta:** cerrada → abierta. No vuelve a cerrarse.

## Valores calculados

Se calculan solo en la app.

- **Semana de una meta semanal:** días cumplidos de lunes a domingo entre las veces pedidas, que son la menor cifra entre `weekly_times` y los días disponibles (RF-27.4).
- **Racha semanal:** semanas completas seguidas, sin pasar de `restarted_on` ni del último cambio de ritmo. La actual suma si ya está completa.
- **Porcentaje de una meta semanal en un mes:** cada semana pertenece al mes de su lunes, para no contarla dos veces.
- **Propuesta de subir:** 7 días cumplidos o más desde `ramp_since`, sin haber llegado a `ramp_to`. El nuevo valor no pasa de `ramp_to`.
- **Mejor hora:** la franja de dos horas con más días cumplidos, desde 10 días con hora. Si hay empate, la más temprana.
- **Meta más constante del mes:** la de mayor porcentaje, con 4 días o más que tocaban.
- **Resumen del año:** no incluye metas ya eliminadas, porque sus registros ya no existen; sus días siguen contando en la planta (S-65).
