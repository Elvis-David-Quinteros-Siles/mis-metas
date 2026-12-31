# Plan técnico: versión 3

**Estado:** propuesto el 2026-12-31, espera aprobación. Describe solo lo que cambia respecto a los planes de las versiones 1 y 2 · Las decisiones `P-xx` y los supuestos `S-xx` están en `spec.md`.

## Resumen

La arquitectura no cambia y no hay paquetes nuevos. El servidor guarda y reparte; el teléfono calcula. Lo más delicado son tres cosas: la racha en semanas, que Hoy no se llene y que `changes` no se vuelva lenta con diez tablas más.

## Lo que ya existe y se aprovecha

| Pieza actual | Uso nuevo |
| --- | --- |
| Un `Schedule` sin días, que hoy marca el tiempo en «Borradas» | Es también la pausa. La app 13 ya lo entiende y no hace falta otra tabla |
| `Schedule` con fecha de inicio | Lleva `weeklyTimes`, así un cambio de ritmo no toca lo anterior (RF-27.7) |
| `isDueOn`, única regla de «le toca» | Racha, rescate, avisos y «Tu mes» respetan la pausa sin cambios |
| `removed` y `revision` de los premios | Mismo patrón para todo lo que se pueda quitar |
| Plantillas de la guía de inicio | Se amplían y se ordenan por área |

## Compatibilidad con la app 13 (RNF-13, RNF-14)

| Riesgo encontrado en el código actual | Respuesta |
| --- | --- |
| La app 13 exige días en cada horario | Una meta semanal lleva los siete días además de `weeklyTimes` |
| La app 13 cambia los días de una meta en pausa. El horario que la reanuda, ya guardado con fecha futura, desharía el cambio | Al cambiar los días, el servidor quita los horarios posteriores a hoy (S-119) |
| La app 13 cambia los días de una meta semanal | `days` sin `weeklyTimes` la convierte en una meta de días fijos: es lo que la persona pidió |
| La app 13 cambia la cantidad de una meta que sube poco a poco | El servidor quita la subida si ya no tiene sentido (cantidad nula o igual o mayor que el final) |
| La app 13 desmarca un día con motivo u hora | `NONE` borra la hora; quitar `skipped` borra el motivo |
| Un valor nuevo en un tipo enumerado conocido | Ninguno crece. Los nuevos solo aparecen en campos que la app 13 no pide |
| Volver a la imagen anterior del servidor | Las migraciones solo agregan. La imagen anterior ignora `weekly_times` y muestra todos los días |

**Orden de publicación, siempre:** copia de la base → servidor nuevo → comprobar con la app 13 → publicar el APK.

## Servidor

### Módulos

| Módulo | Cambio |
| --- | --- |
| `goal` | Áreas, pausa, veces por semana, «para dejar», subida, motivo y hora |
| `planner` (nuevo) | Metas grandes, pasos, tareas, fechas especiales y lo elegido para un día |
| `journal` (nuevo) | Notas, revisiones del mes, cartas y «Lo logré» |
| `ai` | `GoalWeek` aplica S-121. No recibe nada de `planner` ni de `journal` (P-37); una regla de ArchUnit lo impide |
| `sync` | `changes` incluye lo nuevo |

### Velocidad de `changes`

Hoy, si no hay nada nuevo, responde con una consulta. Si lo hay, lee ocho tablas aunque solo haya cambiado una. Con diez más serían dieciocho, y RNF-02 ya está al límite (P-31). La consulta completa pasa de 61 a 138 campos, por debajo del límite de complejidad de 200.

**Respuesta:** antes de leer, una sola consulta averigua qué tablas tienen algo posterior a la revisión pedida, con los índices que ya existen por (`user_id`, `revision`). Después se leen solo esas. Marcar una meta y sincronizar pasa de leer ocho tablas a leer una. Se hace primero, en la parte 3.0, y se mide antes y después.

### Limpieza diaria

- Las tareas hechas hace más de 30 días se quitan y se vacía su texto (S-111).
- Quitar una nota, carta, tarea, paso, meta grande, área, fecha o elemento de «Lo logré» vacía sus textos en el momento.

## Sincronización

| Dato | Regla |
| --- | --- |
| Área, veces por semana, «para dejar», subida, pausa | Campos de la meta: `baseRevision` y reintento, como los demás |
| Áreas, metas grandes, pasos, tareas, fechas, elección del día, revisión, «Lo logré» | Gana la última operación recibida |
| Nota del día | `baseRevision`. Con `CONFLICT`, la app guarda las dos y la persona elige (S-110) |
| Carta | No se edita. Abrirla o quitarla no tiene vuelta atrás |
| Motivo y hora | Viajan con el registro del día |

- Pausar todas las metas son varias operaciones, una por meta: si falla una, las demás siguen.
- La cola ya admite operaciones sin meta. Se amplía para que un paso espere a su meta grande y una meta, a su área.
- Eliminar una meta también la quita de la elección del día.

## App

### Funciones

`planner` y `journal` son nuevas, con las mismas capas. «Mis metas» y las áreas van en `goals`; la comparación, la revisión y el resumen del año, en `month`.

| BLoC | Eventos principales | Estado |
| --- | --- | --- |
| `TodayBloc` (cambia) | Marcar tareas y pasos, elegir motivo | Añade semanales completas, tareas, fecha especial y ofertas |
| `LibraryBloc` | Buscar, filtrar, pausar | Metas activas, en pausa y grandes |
| `AreasCubit` | Crear, renombrar, quitar | Áreas y límite |
| `ProjectBloc` | Pasos, fecha, terminar | Avance y paso siguiente |
| `TomorrowCubit` | Elegir, agregar tarea | Metas y tareas de mañana |
| `DayNoteCubit` | Escribir, elegir ánimo, resolver conflicto | Nota de una fecha |
| `ReviewCubit` | Responder | Números del mes o del año |
| `MemoriesCubit` | Escribir y abrir cartas, agregar logros | Cartas y «Lo logré» |

### Racha en semanas

- Se escribe junto a la racha diaria en `TrackedGoal`, y comparte `isDueOn`.
- Por cada semana: veces pedidas = la menor entre `weeklyTimes` y los días disponibles (RF-27.4). Con cero, la semana se salta.
- Una meta puede haber pasado de días fijos a veces por semana. La racha actual cuenta en la unidad vigente y se detiene en el cambio; la mejor racha mira solo los tramos de la unidad vigente, para no comparar días con semanas.

### Hoy sin llenarse (RNF-16)

- Cada bloque nuevo existe solo si tiene contenido. Las imágenes de referencia de la versión 2 deben pasar sin cambios.
- Como máximo una oferta a la vez, en este orden: carta, revisión del mes, resumen del año, subir poco a poco. Las demás esperan a que se cierre.
- La nota y «Preparar mañana» entran por un solo acceso, debajo de las metas.

### Avisos

- La pausa se respeta sola, por `isDueOn`. Falta un caso: el aviso general que sigue a los 14 días no debe programarse si todas las metas están en pausa sin fecha, y debe empezar después de la fecha si la tienen.
- El recuerdo de una fecha especial se agrega al aviso de mañana. Su nombre solo se ve en la pantalla bloqueada si la persona lo activó (RF-06.8).

### Buscador

Se busca en memoria sobre las metas ya cargadas, con el texto sin tildes ni mayúsculas. Para 200 metas no hace falta un índice; RNF-17 lo comprueba.

### Diseño

Antes de programar las pantallas de cada parte se muestra una propuesta visual a la persona. Doce colores de área se comprueban con contraste AA en claro y oscuro, siempre con ícono.

## Pruebas

Se mantienen los tipos anteriores. Se agregan:

| Qué | Cómo |
| --- | --- |
| Actualizar desde la app 13 (RNF-13) | Base con el esquema 8 y cambios sin enviar, abierta con cada esquema nuevo |
| App 13 con el servidor nuevo (RNF-14) | Sus consultas y operaciones exactas, guardadas en un archivo, como se hizo con la app 8. La de la app 8 se conserva |
| Racha en semanas | Ejemplo de RF-27; historiales al azar contra una versión lenta y evidente de la regla |
| Metas de días fijos | Mismo resultado que antes en historiales al azar |
| `changes` por tablas | Cada tipo de cambio llega; páginas cortadas a la mitad; la misma respuesta que la forma anterior |
| Registros del servidor (RNF-15) | Se escriben textos reconocibles en cada campo nuevo y se buscan en los registros |
| Privacidad de la IA (P-37) | Se revisa el cuerpo exacto de la petición con notas, tareas y cartas en la cuenta |
| Hoy igual que antes (RNF-16) | Imágenes de referencia de la versión 2, sin actualizarlas |
| Fechas | Reloj simulado: 29 de febrero, cambio de año, lunes y semanas partidas entre dos meses |

## Publicación

- Un APK por parte, y el servidor antes de cada uno. La parte 3.0 publica la versión 0.3.0, después de cerrar T138 y T161 (P-38).
- El guion que restaura la cuenta de demostración incluye las tablas nuevas de cada parte.
- La política de privacidad se publica antes que el APK en la parte 3.2 (tareas y fechas), 3.3 (notas, ánimo, motivos y hora) y 3.4 (cartas). Dice con claridad que quien administra el servidor puede leer esos textos (P-36).

## Lo que necesito de la persona

| Para | Qué |
| --- | --- |
| Empezar | Aprobar este plan, el modelo de datos, el contrato y las tareas |
| Publicar la parte 3.0 | La lista del teléfono de la versión 2 |
| Cada parte | Aprobar el diseño, probar el APK y autorizar la publicación |

## Riesgos

| Riesgo | Respuesta |
| --- | --- |
| Hoy pierde sus 10 segundos | RNF-16, una oferta a la vez y prueba de la persona en cada parte |
| La racha semanal confunde | Siempre lleva la palabra «semanas», y el avance se ve en la meta |
| `changes` se vuelve lenta | Consulta previa por tabla, medida en cada parte con el flujo «Rendimiento» |
| Las notas son más sensibles que las metas | Fuera de avisos, registros e IA; se vacían al borrarlas. Las copias diarias las conservan hasta que caducan, y la política lo dirá |
| La versión es grande | Cinco partes independientes: se puede parar después de cualquiera |

## Revisión contra la constitución

| Regla | Estado |
| --- | --- |
| 1, 9 | Cada tabla y campo responde a un `RF`. Ningún paquete nuevo; pausa y semana reutilizan los horarios |
| 2 | Cumple: ArchUnit cubre `planner` y `journal` |
| 3 | Todo funciona sin internet |
| 4, 5 | Todo se lee y escribe con el `userId` del token. Un área o meta grande ajena responde como inexistente |
| 6 | No hay IA nueva |
| 7 | Cumple: lo no hecho pasa al día siguiente sin decirlo, y menos que el mes anterior no se comenta |
| 8, 10 | Se comprueba en cada parte |
