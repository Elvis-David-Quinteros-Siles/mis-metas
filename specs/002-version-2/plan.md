# Plan técnico: versión 2

**Estado:** aprobado el 2026-12-27. Describe solo lo que cambia respecto a `specs/001-version-1/plan.md` · Las decisiones `P-xx` y los supuestos `S-xx` están en `spec.md`.

## Resumen

La arquitectura no cambia. Casi todo lo nuevo se calcula en el teléfono; el servidor guarda y reparte los datos. Lo más delicado es que la app 8 siga funcionando mientras la gente actualiza.

## Compatibilidad con la versión 1 (RNF-09, RNF-10)

| Riesgo encontrado en el código actual | Respuesta |
| --- | --- |
| La app 8 lee `status` buscando su nombre en una lista. Un valor nuevo la detiene y no vuelve a sincronizar | Los tipos enumerados que ya conoce no crecen. «Hoy no puedo» viaja como `status: NONE` con `skipped: true` |
| La app 8 pide solo los campos que conoce y avanza su revisión | Al actualizar, la app olvida su revisión y descarga todo otra vez |
| La app 8 marca metas con cantidad sin saberlo | El servidor completa `amount` al recibir `DONE` y lo vacía con `NONE` |
| La app 8 edita una meta sin enviar los campos nuevos | Un campo ausente no cambia, como ya ocurre |
| Volver a la imagen anterior del servidor | Las migraciones solo agregan, con valores por defecto |

**Orden de publicación, siempre:** copia de la base → servidor nuevo → comprobar con la app anterior → publicar el APK.

## Servidor

### Módulos

| Módulo | Cambio |
| --- | --- |
| `auth` | Recuperar la contraseña. `MailPort` con adaptadores `off` y `smtp` |
| `goal` | `skipped`, reinicio, descansos, cantidades, duración e importante |
| `progress` (nuevo) | Premios, retos y `account_gardens` |
| `ai` | Chat, resumen y orden, con su propio puerto |
| `sync` | `changes` incluye lo nuevo en las mismas páginas |

`goal` avisa a `progress` de los días de una meta que se elimina mediante un puerto de salida: todo ocurre en la misma transacción.

### Rutas nuevas (parte 2.0)

| Ruta | Acceso | Entrada | Respuesta |
| --- | --- | --- | --- |
| `POST /auth/password/forgot` | Pública, con límite | `email` | 202 siempre; 503 `MAIL_UNAVAILABLE` sin servicio de correo |
| `POST /auth/password/reset` | Pública, con límite | `email`, `code`, `password` | 200 con tokens, para entrar sin otro paso; 400 `CODE_INVALID` igual para código incorrecto, vencido, usado o cuenta inexistente |

- El correo se envía después de responder, para que el tiempo de respuesta no revele si la cuenta existe. Al comprobar el código de una cuenta inexistente se calcula igual un hash.
- El código sale de un generador seguro. El quinto intento fallido se cuenta con la fila bloqueada, para que dos peticiones a la vez no lo esquiven.
- Si el envío falla, se anota un error sin correo ni código. La persona puede pedir otro.
- Sin servicio de correo configurado (`off`), la ruta responde 503 y la app lo dice.
- Variables nuevas: `MISMETAS_MAIL_PROVIDER`, `MISMETAS_MAIL_HOST`, `MISMETAS_MAIL_PORT`, `MISMETAS_MAIL_SECURITY`, `MISMETAS_MAIL_USER`, `MISMETAS_MAIL_PASSWORD` y `MISMETAS_MAIL_FROM`. La contraseña la escribe la persona en el servidor, como la clave de la IA.

### IA

- Un puerto nuevo, `CompanionPort`, con `chat`, `summarizeWeek` y `planDay`. Se separa de `GoalCoachPort` porque recibe datos de las metas, y así se ve en un solo lugar qué se envía.
- `CompanionContext` es el único objeto que sale hacia el proveedor. Solo tiene los campos de P-25 y P-29; una prueba comprueba que no hay correo, foto ni porqué.
- Las metas se nombran ante el modelo con números («meta 1»), nunca con sus ids. El servidor los traduce y descarta los que no existan.
- El texto de metas y mensajes va como datos, separado de las instrucciones. La respuesta cumple un esquema JSON y se valida antes de usarla.
- Peligro (RF-23.4): el modelo solo avisa; el mensaje de apoyo es el texto fijo de la versión 1.
- Límite, tiempo máximo de 18 s, devolución de la consulta si falla y adaptador falso: igual que en la versión 1.

## Sincronización

| Dato | Regla |
| --- | --- |
| Descansos y premios | Gana la última operación recibida |
| Retos | El primero que llega queda activo; el otro teléfono adopta su id (S-77) |
| Reinicio, cantidad, duración, importante | Campos de la meta: `baseRevision` y reintento, como los demás |
| Cantidad del día | `addAmount` envía la suma, no el total. Repetir la operación no suma dos veces |
| Planta | `garden` llega con la misma revisión que la eliminación |

- Al recibir un registro, la app muestra lo del servidor más las sumas que faltan enviar. Hoy solo conserva el último cambio pendiente; hay que extenderlo a varios.
- Si se pierde la respuesta de una suma, el total puede verse aumentado un momento. Se corrige al reenviarla, que ocurre enseguida.
- Un descanso no pertenece a una meta: la cola debe admitir operaciones sin `goalId` que no se bloqueen entre sí.
- Quitar una meta eliminada también quita sus premios, retos y celebraciones del teléfono.
- La consulta `changes` crece; se comprueba que siga por debajo de la complejidad 200 y de los 300 ms (RNF-02).

## App

### Funciones nuevas

`progress` (planta, logros, premios, retos), `timer` y `companion` (chat, resumen, orden), con las mismas capas. «Le toca» se escribe una sola vez en el dominio de `goals`, y la usan racha, rescate, avisos y «Tu mes».

| BLoC | Eventos principales | Estado |
| --- | --- | --- |
| `TodayBloc` (cambia) | Descansar, no puedo, sumar, escribir cantidad | Añade descanso, avance parcial e importantes |
| `RecoverBloc` | Pedir código, cambiar contraseña | Correo, código y error |
| `HistoryBloc` | Cambiar de mes | Mes de una meta |
| `PlantBloc` | Guardar premio, disfrutarlo, celebrar | Etapa, logros y premios |
| `TimerBloc` | Iniciar, pausar, seguir, terminar | Tiempo restante y cómo contarlo |
| `ChatCubit` | Escribir, reintentar, aceptar o descartar una propuesta, borrar | Conversación, límite y error |
| `WeekCubit` | Resumir | Números, resumen, límite y error |
| `OrderCubit` | Elegir minutos, proponer, usar | Metas que faltan y orden ofrecido |

### Temporizador

- Guarda horas de inicio y tiempo acumulado; el tiempo se calcula por diferencia. Por eso no importa si Android duerme o cierra la app.
- Al iniciar se programa un aviso para el final, con el paquete de avisos que ya se usa. Pausar o terminar lo cancela.
- Un aviso permanente muestra la cuenta atrás, que dibuja Android.
- Si la persona cambia la hora del teléfono mientras corre, el tiempo se desvía. Se acepta.
- Mantener la pantalla encendida son pocas líneas de Kotlin; no hace falta otro paquete.

### Diseño

- Planta y celebraciones se dibujan con el mismo sistema que Sol, sin imágenes ni paquetes nuevos. Se apagan con reducción de movimiento (RF-15.6).
- Antes de programar las pantallas de cada parte se muestra una propuesta visual a la persona, como se hizo con Sol (P-18).
- Hoy conserva el gesto de un toque. Descanso, «hoy no puedo» y lo demás van en un menú de la meta o del día.
- Las frases del día están en el archivo de idioma y se eligen por la fecha.

### Paquetes

| Parte | Nuevo | Motivo |
| --- | --- | --- |
| 2.0 | Servidor: `spring-boot-starter-mail` | Enviar correo por SMTP |
| 2.3 | App: `just_audio` 0.10.6 | Sonido de fondo en bucle sin cortes; Flutter no trae uno. Se detiene solo si entra una llamada |

Ninguno más. Las versiones exactas se comprueban en la tarea que las instala.

## Pruebas

Se mantienen los tipos de la versión 1. Se agregan:

| Qué | Cómo |
| --- | --- |
| Actualizar desde la versión 1 (RNF-09) | Base de Drift con el esquema 4, metas, registros, fotos y cambios pendientes; se abre con cada esquema nuevo |
| App 8 con el servidor nuevo (RNF-10) | Las consultas y operaciones exactas de la app 8, guardadas en un archivo, contra el servidor nuevo en CI |
| Servidor anterior con la base nueva | La imagen publicada arranca tras las migraciones |
| Cantidades | Dos teléfonos simulados con cortes al azar: el total es la suma de los dos |
| Mucho historial (RNF-01) | 10 metas con 3 años de registros: calcular Hoy, planta y mejor racha |
| Temporizador | Reloj simulado: pausa, cierre, reinicio y paso de medianoche. En el teléfono, RNF-11 |
| Correo | Un buzón en memoria en las pruebas; SMTP contra un servidor mínimo dentro de la prueba |
| Datos enviados a la IA | Se revisa el cuerpo exacto de la petición |

## Publicación

- Un APK por parte, y una actualización del servidor antes de cada uno. La parte 2.0 publica la versión 0.2.0.
- El guion que restaura la cuenta de demostración debe incluir las tablas nuevas de cada parte.
- La política de privacidad cambia en la parte 2.0 (servicio de correo) y en la 2.4 (qué se envía a la IA). Debe estar publicada antes que el APK.

## Lo que necesito de la persona

| Para | Qué |
| --- | --- |
| Parte 2.0 | Autorizar el buzón en su servidor de correo (P-28, hecho) y confirmar que los correos llegan a la bandeja de entrada |
| Parte 2.4 | La clave nueva de Groq en el servidor |
| Cada parte | Aprobar el diseño, probar el APK y autorizar la publicación |

## Riesgos

| Riesgo | Respuesta |
| --- | --- |
| Cambiar la regla de la racha altera rachas actuales | Sin descansos ni reinicios el resultado debe ser idéntico; una prueba compara la regla nueva con la anterior en historiales al azar |
| El VPS no puede conectar con el servicio de correo | Comprobado en T100: el contenedor conecta por el puerto 465 |
| Los correos llegan a la carpeta de no deseados | Registros SPF y DKIM del dominio; se prueba con cuentas reales |
| El aviso del temporizador llega tarde con ahorro de batería | «Hora exacta» y explicación (S-80); se mide en el teléfono |
| Hoy se llena de botones | Diseño aprobado antes de programar, y medir que marcar siga siendo un toque |
| El nivel gratis de Groq se agota con el chat | Límite de 10 y alternativas sin IA (RF-23.8) |

## Revisión contra la constitución

| Regla | Estado |
| --- | --- |
| 1, 9 | Cada tabla, ruta y paquete responde a un `RF`. Lo calculable no se guarda |
| 2 | Cumple: `MailPort` y `CompanionPort` son puertos; ArchUnit cubre también `progress` |
| 3 | Todo funciona sin internet, salvo recuperar la contraseña y la IA, que tiene alternativa |
| 4, 5 | Las metas para la IA se leen con el `userId` del token. Correo y clave de IA viven en el servidor |
| 6 | Las propuestas del chat y el orden del día se aceptan antes de aplicarse |
| 7 | Cumple: días sumados, planta que no se marchita y descansos sin comentarios |
| 8, 10 | Se comprueba en cada parte |
