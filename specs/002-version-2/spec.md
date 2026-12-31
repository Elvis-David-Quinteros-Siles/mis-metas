# Especificación: versión 2, motivación

**Estado:** aprobada el 2026-12-27; avance en `tasks.md` · **Fecha:** 2026-12-27 · **Origen:** `docs/especificacion.md`, «Versión 2: motivación» · **Plataforma:** solo Android

La versión 1 sigue vigente en `specs/001-version-1/spec.md`. Este archivo solo describe lo que se agrega o cambia. La numeración continúa la de la versión 1 para que cada prueba tenga un requisito único.

## Producto

**Problema:** la persona ya recuerda sus metas, pero pierde las ganas después de unos días o deja la app cuando falla uno.

**Respuesta:** ver el avance crecer, poder descansar sin perderlo y hacer la meta desde la misma app.

**Lo que no cambia:** abrir, marcar y cerrar sigue tomando unos 10 segundos. Todo lo nuevo es opcional y nada regaña.

### Alcance

Día de descanso, «hoy no puedo» y «empezar de nuevo» · porcentaje, mejor racha e historial completo · planta, logros y premios propios · retos de 21 o 30 días · cantidades, temporizador, modo enfoque y sonido · metas importantes y frase del día · chat con IA, resumen semanal y orden del día · recuperar la contraseña.

El calendario del mes ya existe: es «Tu mes» (RF-14).

### Fuera de alcance

- Todo lo de las versiones 3 y 4: áreas, metas grandes, metas de X veces por semana, pausa larga, notas, estado de ánimo, comparación entre meses, widget, voz y metas compartidas
- Bloquear otras aplicaciones o cambiar el modo «No molestar» del teléfono
- Puntos, monedas, compras y tablas de posiciones
- iOS, web y escritorio

### Vocabulario nuevo

| Término | En código | Significado |
| --- | --- | --- |
| Día de descanso | `RestDay` | Fecha en la que no toca ninguna meta |
| Hoy no puedo | `SKIPPED` | Una meta que no toca en una fecha |
| Empezar de nuevo | `restart` | La racha de una meta vuelve a contar desde hoy |
| Día cumplido | `fulfilledDay` | Fecha en la que una meta quedó completa o en su versión mínima |
| Logro | `Achievement` | Haber llegado a 7, 30 o 100 días cumplidos en una meta |
| Premio | `Reward` | Algo que la persona se regala al llegar a un logro o terminar un reto |
| Reto | `Challenge` | Compromiso de 21 o 30 días cumplidos en una meta |
| Cantidad | `target` | Número por alcanzar en el día: «8 vasos» |

## Requisitos funcionales

### RF-16 Días difíciles

Como persona, quiero descansar o faltar con motivo sin sentir que perdí lo avanzado.

- **RF-16.1** Desde Hoy se puede tomar un día de descanso, para hoy o para mañana, y quitarlo.
- **RF-16.2** Con «Hoy no puedo», una sola meta deja de tocar ese día. Se puede deshacer.
- **RF-16.3** Un día de descanso o «hoy no puedo» no rompe la racha ni la aumenta, y no cuenta para el rescate ni para el porcentaje.
- **RF-16.4** En un día de descanso no hay avisos. Una meta con «hoy no puedo» no cuenta como pendiente en el aviso de noche.
- **RF-16.5** Ambos se pueden poner también en los 6 días anteriores, igual que las correcciones (RF-04.5).
- **RF-16.6** «Empezar de nuevo» hace que la racha de una meta cuente desde hoy. Conserva el historial, los logros y la mejor racha, y pide confirmación.
- **RF-16.7** Si una meta ya está cumplida, tomar el descanso conserva lo cumplido y lo sigue contando.

**Ejemplo:** una meta es de todos los días. Se cumplió lunes y martes, el miércoles fue descanso y el jueves se cumplió. La racha es 3.

### RF-17 Progreso

Como persona, quiero ver cuánto he avanzado desde que empecé.

- **RF-17.1** El detalle de una meta muestra su mejor racha y el total de días cumplidos.
- **RF-17.2** «Tu mes» muestra el porcentaje de cada meta y el del mes: días cumplidos entre días programados. Hoy sin marcar no cuenta.
- **RF-17.3** El porcentaje siempre va junto a la cantidad («18 de 22»), sin rojo ni comparación con otras personas.
- **RF-17.4** El historial completo de una meta se recorre mes por mes, desde su creación.
- **RF-17.5** Todo se calcula en el teléfono y funciona sin internet.

### RF-18 Planta, logros y premios

Como persona, quiero que se note que voy avanzando.

- **RF-18.1** Una planta crece con el total de días cumplidos, sumando todas las metas. Sol la acompaña.
- **RF-18.2** La planta nunca se marchita, se encoge ni se muestra triste por días sin cumplir.
- **RF-18.3** Cada meta tiene logros a los 7, 30 y 100 días cumplidos. No hace falta que sean seguidos.
- **RF-18.4** Al llegar a un logro, la app lo celebra una sola vez. La celebración se cierra con un toque y no obliga a esperar.
- **RF-18.5** La persona puede escribir un premio para un logro o un reto. Al llegar, la app se lo recuerda y puede marcarlo como disfrutado.
- **RF-18.6** Una pantalla reúne los logros y los premios. Los que faltan muestran cuánto queda, sin decir que se falló.
- **RF-18.7** Con reducción de movimiento o lector de pantalla, la etapa de la planta y los logros se entienden igual.

### RF-19 Retos

- **RF-19.1** En una meta se puede empezar un reto de 21 o 30 días cumplidos.
- **RF-19.2** Un día sin cumplir no reinicia ni termina el reto: solo no suma.
- **RF-19.3** El detalle muestra el avance («12 de 21»). Hoy lo muestra de forma breve.
- **RF-19.4** Hay un solo reto activo por meta. Se puede dejar en cualquier momento, sin mensaje de fracaso.
- **RF-19.5** Al terminarlo hay una celebración, y la app ofrece otro reto o seguir sin ninguno.

### RF-20 Cantidades

Como persona, quiero anotar avances parciales, como 5 de 8 vasos de agua.

- **RF-20.1** Una meta puede tener una cantidad de 2 a 999 y una unidad escrita por la persona, de hasta 20 caracteres.
- **RF-20.2** En Hoy, un toque suma uno y la meta muestra «5 de 8». Al llegar a la cantidad, queda cumplida.
- **RF-20.3** Se puede restar uno, escribir el número o completarla de una vez, también con lector de pantalla.
- **RF-20.4** Con avance parcial, la meta no está cumplida, pero se ve empezada.
- **RF-20.5** Lo sumado sin internet en dos teléfonos se junta: 3 en uno y 2 en otro son 5.
- **RF-20.6** Cambiar la cantidad no modifica los días anteriores.

### RF-21 Temporizador y modo enfoque

Como persona, quiero hacer la meta con la app sin distraerme.

- **RF-21.1** Una meta puede tener una duración de 1 a 180 minutos.
- **RF-21.2** El temporizador se inicia desde Hoy o el detalle, y se puede pausar, seguir y terminar antes.
- **RF-21.3** Sigue contando bien con la pantalla apagada, con la app cerrada y después de recibir una llamada.
- **RF-21.4** Al terminar, avisa con sonido o vibración y marca la meta como cumplida. Se puede deshacer.
- **RF-21.5** Si se termina antes, la app pregunta si cuenta como cumplida, versión mínima o nada.
- **RF-21.6** El modo enfoque muestra a pantalla completa solo la meta, el tiempo y a Sol, y mantiene la pantalla encendida.
- **RF-21.7** Se puede elegir un sonido de fondo o silencio. Los sonidos vienen en la app y funcionan sin internet.
- **RF-21.8** Solo hay un temporizador a la vez, y vive en el teléfono donde se inició.

### RF-22 Empezar el día

- **RF-22.1** Se pueden señalar hasta 3 metas como importantes. Aparecen primero dentro de su momento.
- **RF-22.2** Las metas en rescate siguen yendo antes que las importantes (RF-04.4).
- **RF-22.3** Hoy muestra una frase breve que cambia cada día. Viene en la app, funciona sin internet y se puede apagar.
- **RF-22.4** Las frases son propias de la app, no citas de otras personas.

### RF-23 IA que acompaña

Como persona, quiero conversar sobre mis metas y recibir ayuda para organizarme.

- **RF-23.1** Antes del primer uso, la app explica qué datos se envían al proveedor de IA y pide aceptación. Sin ella, todo lo demás funciona igual.
- **RF-23.2** En el chat, la persona escribe hasta 500 caracteres y recibe respuestas breves, amables y en español.
- **RF-23.3** Si el chat propone una meta o un cambio, nada se guarda hasta que la persona lo acepta.
- **RF-23.4** Ante un mensaje que indique peligro, responde con el mensaje de apoyo de RF-09.5 y no propone metas. No da diagnósticos ni consejos médicos.
- **RF-23.5** El resumen semanal cuenta lo logrado y sugiere un paso para la semana siguiente. Se genera cuando la persona lo pide.
- **RF-23.6** Para ordenar el día, la persona dice cuántos minutos tiene. La IA propone un orden y qué metas hacer en su versión mínima. Aceptarlo cambia solo el orden de hoy.
- **RF-23.7** Cada mensaje, resumen u orden usa una consulta del límite diario (RF-10.3). La app muestra cuántas quedan.
- **RF-23.8** Si la IA falla, tarda más de 20 segundos o no hay internet, el resumen muestra solo los números, el orden usa importancia y momento, y el chat ofrece reintentar.
- **RF-23.9** La persona puede borrar la conversación.

### RF-24 Recuperar la contraseña

Como persona, quiero volver a entrar si olvidé mi contraseña. · P-27

- **RF-24.1** Desde el inicio de sesión se puede pedir un código por correo. La respuesta es la misma exista o no la cuenta.
- **RF-24.2** El código tiene 6 cifras, vence a los 15 minutos, sirve una sola vez y se anula al quinto intento fallido o al pedir otro.
- **RF-24.3** Con el código y una contraseña nueva válida (RF-01.1), la contraseña cambia, se cierran todas las sesiones y la persona entra en ese teléfono.
- **RF-24.4** Un código incorrecto, vencido o usado muestra el mismo mensaje.
- **RF-24.5** Hay un límite de 3 códigos por cuenta y hora, además del límite por dirección.
- **RF-24.6** Si la cuenta solo entra con Google, el correo lo explica y no lleva código.
- **RF-24.7** Los cambios sin enviar de ese teléfono se conservan.

## Cambios a la versión 1

| Requisito | Cambio |
| --- | --- |
| RF-04.2 | En una meta con cantidad, un toque suma uno en lugar de marcarla completa |
| RF-05.1, RF-05.4 | Un descanso o «hoy no puedo» se trata como un día no programado |
| RF-05 | La racha empieza a contar, como máximo, desde el último «empezar de nuevo» |
| RF-06.3 | El aviso de noche tampoco aparece en un descanso |
| RF-14.1, RF-14.2 | La rueda distingue descanso y avance parcial. Un «día de sol» exige al menos una meta cumplida y ninguna pendiente |
| RF-10.3 | El límite baja a 10 consultas, e incluye chat, resumen y orden |

## Requisitos no funcionales

Siguen vigentes los RNF-01 a RNF-08. Se agregan:

| ID | Requisito | Cómo se comprueba |
| --- | --- | --- |
| RNF-09 | Al instalar la versión 2 encima de la 1 no se pierde ninguna meta, registro, foto ni cambio pendiente | Prueba de migración con una base de la versión 1 |
| RNF-10 | Un teléfono con la versión 1 sigue funcionando con el servidor nuevo y no borra datos de la versión 2 | Prueba con las operaciones de la app anterior |
| RNF-11 | El temporizador se desvía menos de 2 s en 60 minutos con la pantalla apagada | Medición en un teléfono |
| RNF-12 | Ningún registro del servidor contiene mensajes del chat, premios, resúmenes ni códigos de recuperación | Prueba automática y revisión |

## Pantallas

| Pantalla | Cambio |
| --- | --- |
| Hoy | Frase, importantes primero, cantidades, botón de temporizador, «Hoy no puedo» y «Tomar un descanso» |
| Formulario de meta | Cantidad, duración e importante, dentro de «Más detalles» |
| Detalle de meta | Mejor racha, total, reto, premio, historial y «Empezar de nuevo» |
| Tu mes | Porcentaje y descansos |
| Tu planta (nueva) | Planta, logros y premios |
| Enfoque (nueva) | Temporizador a pantalla completa |
| Conversar (nueva) | Chat, resumen semanal y orden del día |
| Ajustes | Frase, sonido, permiso para usar la IA y borrar la conversación |

## Textos de referencia

| Situación | Texto |
| --- | --- |
| Día de descanso | «Hoy descansas. Tu racha te espera.» |
| Hoy no puedo | «Está bien. La vemos la próxima vez.» |
| Empezar de nuevo | «Empezamos desde hoy. Tu historial sigue aquí.» |
| Logro | «¡7 días! Mira cómo crece tu planta.» |
| Dejar un reto | «Listo. Puedes volver a intentarlo cuando quieras.» |
| Terminar antes | «¿Cómo lo contamos?» |
| Código pedido | «Si hay una cuenta con ese correo, te enviamos un código.» |
| Código que no sirve | «Ese código no sirve. Revísalo o pide otro.» |

## Entrega por partes

Cada parte termina con su propio APK, y la persona lo prueba antes de seguir.

| Parte | Contenido | Por qué en este orden |
| --- | --- | --- |
| 2.0 | Recuperar la contraseña (RF-24) | Quien la olvida pierde hoy el acceso a su cuenta |
| 2.1 | Días difíciles y progreso (RF-16, RF-17), migración (RNF-09, RNF-10) | Evita que alguien abandone por fallar un día. Cambia la racha, base de lo demás |
| 2.2 | Planta, logros, premios y retos (RF-18, RF-19) | Usa los días cumplidos de la parte 2.1 |
| 2.3 | Cantidades, temporizador e inicio del día (RF-20 a RF-22) | Cambia el gesto principal de Hoy; conviene probarlo aparte |
| 2.4 | IA que acompaña (RF-23) | Necesita la clave de Groq en el servidor y la duración de las metas |

## Decisiones y supuestos

### Decisiones aprobadas

La persona aprobó P-20 a P-30 el 2026-12-27, y P-31 el 2026-12-31.

| ID | Tema | Decisión |
| --- | --- | --- |
| P-20 | Partes | Las cuatro, una por una y en el orden de la tabla |
| P-21 | Logros y retos | Cuentan días sumados, no seguidos: un mal día no borra lo avanzado |
| P-22 | Planta | Una sola, que suma todas las metas |
| P-23 | Descansos | Sin límite, y sin comentarios sobre cuántos se toman |
| P-24 | Chat | Solo en el teléfono; se borra al cerrar sesión |
| P-25 | Datos para la IA | El mensaje y, de las metas activas, texto, días, momento y cumplimiento de los últimos 7 días. Nunca correo, fotos ni porqué |
| P-26 | Límite de la IA | 10 consultas por persona al día (S-103): el nivel gratis de Groq se comparte entre todas las cuentas (P-16) |
| P-27 | Recuperar la contraseña | Se agrega antes de la parte 2.1 (RF-24) |
| P-28 | Servicio de correo | Servidor de correo propio por SMTP, con un buzón que solo envía. Si los correos llegaran a «no deseados», Resend, sin tocar el código (cambiado el 2026-12-27) |
| P-29 | Datos para ordenar el día | Además de P-25: duración, si la meta es importante y si tiene versión mínima (sí o no) |
| P-30 | Sonidos | Los genera un guion propio del repositorio (lluvia, mar y una campana) |
| P-31 | Velocidad del servidor (RNF-02) | Se acepta la medida del 2026-12-29: cumple en las máquinas rápidas de GitHub (222 a 292 ms) y no en las lentas (311 a 457 ms), sin retroceso. Se vuelve a mirar si crece el número de cuentas |

### Supuestos

Se aplicarán si la persona no dice lo contrario.

- **S-62** Descansos, «hoy no puedo», reinicios, premios, retos, cantidades, duración e importantes se sincronizan entre teléfonos. La planta, los logros, los porcentajes y la mejor racha no se guardan: se calculan.
- **S-63** Corregir un día puede quitar un logro recién alcanzado. Si se vuelve a alcanzar, no se celebra otra vez en ese teléfono.
- **S-64** Al instalar la versión 2, los logros ya alcanzados con el historial aparecen sin una celebración por cada uno: hay un solo mensaje.
- **S-65** Los días cumplidos de una meta en «Borradas» siguen contando para la planta hasta que la meta se elimina. Al eliminarla, la planta conserva la etapa a la que llegó, y para eso se guarda solo un número por cuenta.
- **S-66** Si la mejor racha es la actual, se muestra una sola vez.
- **S-67** Una meta puede tener cantidad o duración, pero no las dos.
- **S-68** En una meta con cantidad, la versión mínima se registra igual que hoy, manteniendo presionada o con «Mínimo».
- **S-69** Los minutos cumplidos con el temporizador no se guardan: solo el resultado del día.
- **S-70** Si el temporizador termina después de medianoche, el registro es del día en que se inició.
- **S-71** El orden del día no se guarda en la cuenta y termina a medianoche.
- **S-72** Los sonidos deben ser propios o de licencia libre compatible con un repositorio público.
- **S-73** La versión 1 muestra un descanso o «hoy no puedo» como un día sin marcar. Se corrige al actualizar la app.
- **S-74** La mejor racha es la serie más larga de todo el historial, sin mirar los reinicios. Así nunca baja ni es menor que la actual.
- **S-75** Un día cumplido es cualquier registro completo o mínimo, aunque después cambien los días de la meta.
- **S-76** Un reto terminado sigue terminado aunque después se corrija un día.
- **S-77** Si dos teléfonos sin internet empiezan un reto en la misma meta, vale el primero que llega al servidor.
- **S-78** Dos teléfonos pueden señalar juntos más de 3 metas importantes. Se muestran todas y la app no deja señalar otra hasta bajar de 3.
- **S-79** Si Android cierra la app con el temporizador en marcha, el aviso llega igual y la meta se marca al volver a abrirla, en el día en que se inició.
- **S-80** El aviso del temporizador es puntual si «Hora exacta» está permitida (RF-06.7). Si no, el tiempo se cuenta bien, pero el aviso puede retrasarse. La app lo dice al iniciar el primero.
- **S-81** El sonido de fondo suena mientras el modo enfoque está abierto. Al salir, se detiene.
- **S-82** La aceptación para usar el chat, el resumen y el orden se guarda en cada teléfono. «Crear» y «Mejorar» con IA siguen como en la versión 1, porque solo envían lo que la persona escribe ahí.
- **S-83** Recuperar la contraseña no reabre el registro con correo, que sigue cerrado en el servidor publicado.
- **S-84** Al cambiar la contraseña, otro teléfono puede seguir conectado hasta 15 minutos: lo que le queda a su token de acceso.
- **S-85** Después de «Empezar de nuevo», los días anteriores no ponen la meta en rescate: sería recordar justo lo que se quiso dejar atrás.
- **S-86** Diseño aprobado de la parte 2.1. «¿Un día difícil?», debajo de las metas, abre una hoja con «Descansar hoy», «Descansar mañana» y «Hoy no puedo» para cada meta pendiente. En un día anterior ofrece lo mismo para ese día. En un descanso Sol duerme y las metas quedan aparte.
- **S-87** Una meta en descanso o con «Hoy no puedo» se puede marcar igual con un toque, y entonces cuenta (RF-16.7).
- **S-88** En el detalle, el calendario de cada mes reemplaza al sendero de los últimos 30 días (S-57): dice lo mismo y llega hasta la creación de la meta. «Hoy no puedo» y «Empezar de nuevo» van debajo.
- **S-89** Una racha, una mejor racha o un porcentaje en cero no se muestran: no aportan y suenan a regaño.
- **S-90** La planta tiene 8 etapas, según el total de días cumplidos: semilla (0), brote (1), hojas (10), planta joven (30), arbolito (75), árbol joven (150), árbol con frutos (300) y gran árbol (600). Con tres metas diarias llega a árbol joven en unos dos meses. Desmarcar un día marcado por error puede bajar una etapa; un día sin cumplir, nunca.
- **S-91** El día en que empieza un reto ya cuenta, si la meta se cumple ese día. El avance no pasa del total del reto.
- **S-92** Un logro se celebra en el teléfono donde se marcó el día. Los que llegan de otro teléfono, o al entrar en uno nuevo, aparecen en «Tu planta» sin celebración.
- **S-93** Diseño aprobado de la parte 2.2. La planta crece hasta ser un árbol con frutos, en una maceta que siempre sonríe, y conserva los colores de la app. A «Tu planta» se llega desde Tu mes y desde una celebración. El reto se empieza y se sigue en el detalle de la meta; Hoy solo muestra «Reto: 12 de 21».
- **S-94** El premio de un logro se escribe y se cambia en «Tu planta», y el de un reto, al empezarlo o en su menú. Dejar un reto pide confirmación, porque no se puede reanudar. El mensaje único por los logros que ya había (S-64) es una tarjeta en Hoy, que se queda hasta que la persona la cierra.
- **S-95** Cambiar la cantidad de una meta vale desde hoy; un día ya cumplido sigue cumplido hasta que se vuelva a tocar. «Hoy no puedo» y su «Deshacer» conservan lo sumado ese día. Sumar en una meta que ya no tiene cantidad se rechaza.
- **S-96** Diseño de la parte 2.3, aprobado por la persona. En una meta con cantidad, cada toque suma uno; ya cumplida, un toque más abre la hoja de la cantidad en vez de borrar lo sumado. Cantidad, tiempo e importante están en «Más detalles». La frase del día se apaga en Ajustes, y esa elección vive en el teléfono.
- **S-97** Los avisos del temporizador no dicen el nombre de la meta, porque se ven con el teléfono bloqueado. Al terminar antes, el tiempo queda en pausa hasta que la persona decide cómo contarlo o sigue. Empezar otro con uno en marcha muestra el primero.
- **S-98** «Los últimos 7 días» incluyen hoy, que solo cuenta si la meta ya se cumplió. Los descansos, «Hoy no puedo» y lo anterior a «Empezar de nuevo» no se envían como días fallados. Para ordenar el día se aceptan de 1 a 720 minutos. Sin metas no se consulta a la IA, y no se gasta una consulta. Un cambio propuesto conserva los días y el momento de la meta.
- **S-99** Diseño de la parte 2.4, aprobado por la persona. A Sol se llega tocando su frase en Hoy, que conserva sus palabras de ánimo y lleva un ícono de conversación. «Ordenar mi día» aparece en Hoy cuando faltan dos metas o más. La aceptación de RF-23.1 se pide una vez y vale para conversar, resumir y ordenar.
- **S-100** Abrir «Mi semana» es pedir el resumen, y usa una consulta. En el orden de hoy, marcar una meta no la mueve de su sitio; las que se crean después van al final. Un mensaje sin respuesta se queda en la conversación hasta que se repite o se borra.
- **S-101** Probado con el modelo real el 2026-12-29. Si la persona pide otro día u otro momento para una meta que ya existe, Sol le dice que puede cambiarlo al editarla, y no propone un cambio.
- **S-102** Sol recibe también el momento de cada meta, para no proponer «después de desayunar» en una meta de la noche (P-25). Aprobado por la persona el 2026-12-29.
- **S-103** La cuenta de Groq permite 100 consultas al día y 8000 tokens por minuto entre todas las personas. Por eso el límite baja de 20 a 10 (P-26). Aprobado por la persona el 2026-12-29.
- **S-104** Si Sol propone cambiar una meta con cantidad o duración, el cambio conserva su texto y solo ajusta la rutina y la versión mínima. Sin esto quedaba «Leer 5 páginas» con «1 de 10 páginas», porque Sol no recibe la cantidad ni la cambia. Visto en el emulador el 2026-12-29.

## Siguiente paso

El diseño técnico está en `plan.md`, `data-model.md` y `contracts/schema.graphqls`; el trabajo, en `tasks.md`. Todo está aprobado; las partes se hacen de una en una.
