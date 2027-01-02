# Especificación: versión 3, organización y reflexión

**Estado:** aprobada el 2026-12-31; avance en `tasks.md` · **Fecha:** 2026-12-31 · **Origen:** `docs/especificacion.md`, «Versión 3: organización y reflexión» · **Plataforma:** solo Android

Las versiones 1 y 2 siguen vigentes en `specs/001-version-1/spec.md` y `specs/002-version-2/spec.md`. Este archivo solo describe lo que se agrega o cambia. La numeración continúa la de la versión 2.

## Producto

**Problema:** con más metas, Hoy se llena y cuesta encontrar algo. Además, no todo es una meta diaria: hay cosas de tres veces por semana, proyectos con final y tareas de una sola vez. Y la app cuenta días, pero no ayuda a entender cómo fueron.

**Respuesta:** ordenar las metas por áreas, admitir otros ritmos y dejar un lugar breve para reflexionar.

**Lo que no cambia:** abrir, marcar y cerrar sigue tomando unos 10 segundos. Todo lo nuevo es opcional y nada regaña. Quien no use nada de esto ve Hoy igual que en la versión 2 (RNF-16).

### Alcance

Áreas, buscador y filtros · pausa, plantillas por área y límite de metas propio · metas de X veces por semana, hábitos para dejar y subir poco a poco · metas grandes con pasos, tareas sueltas, fechas especiales y plan de mañana · nota del día, estado de ánimo y motivos · mejor hora, comparación entre meses y revisión del mes · carta al yo del futuro, «Lo logré» y resumen del año.

### Fuera de alcance

- Todo lo de la versión 4: widget, voz, metas compartidas, colores a elección y copia de los datos
- Funciones nuevas de IA. Lo nuevo no se envía al proveedor (P-37)
- Leer o escribir en el calendario del teléfono
- Diagnósticos o consejos de salud a partir del estado de ánimo
- iOS, web y escritorio

### Vocabulario nuevo

| Término | En código | Significado |
| --- | --- | --- |
| Área | `Area` | Parte de la vida a la que pertenece una meta: «Salud» |
| Pausa | `GoalPause` | Fechas en las que una meta no toca |
| Meta semanal | `weeklyTimes` | Meta de X veces por semana, en los días que se quiera |
| Hábito para dejar | `quitting` | Meta que consiste en no hacer algo |
| Meta grande | `Project` | Algo con final, dividido en pasos |
| Paso | `ProjectStep` | Parte de una meta grande que se hace una vez |
| Tarea suelta | `Task` | Algo por hacer una sola vez |
| Fecha especial | `SpecialDate` | Día para recordar: «Cumpleaños de mamá» |
| Nota del día | `DayNote` | Texto y ánimo de una fecha |
| Motivo | `reason` | Por qué no se pudo hacer una meta un día |
| Carta | `Letter` | Texto que se guarda cerrado hasta una fecha |

## Requisitos funcionales

### RF-25 Áreas, buscador y filtros

Como persona con varias metas, quiero encontrarlas y ver a qué parte de mi vida pertenecen.

- **RF-25.1** Una meta puede tener un área. La app trae seis: Salud, Aprender, Trabajo, Familia y amigos, Casa y Para mí.
- **RF-25.2** Las áreas se pueden crear, renombrar y eliminar, hasta 12. Eliminar un área no elimina sus metas: quedan sin área.
- **RF-25.3** Cada área tiene un color y un ícono de la app. El color nunca es la única señal.
- **RF-25.4** «Mis metas» reúne todas las metas activas y en pausa. Se busca por texto sin distinguir mayúsculas ni tildes.
- **RF-25.5** «Mis metas» se filtra por área, momento y estado, y los filtros se pueden combinar y quitar de una vez.
- **RF-25.6** «Tu mes» se puede filtrar por área.

### RF-26 Pausa, plantillas y límite

- **RF-26.1** Una meta se puede pausar desde hoy hasta una fecha o sin fecha final, y reanudar cuando se quiera.
- **RF-26.2** Se pueden pausar todas las metas a la vez, por ejemplo en vacaciones.
- **RF-26.3** Los días en pausa se tratan como no programados: no rompen ni aumentan la racha, y no cuentan para rescate, porcentaje ni avisos.
- **RF-26.4** Si la pausa tiene fecha final, la meta vuelve sola al día siguiente.
- **RF-26.5** Al crear una meta se puede partir de una plantilla, ordenada por área. Funciona sin internet y se puede cambiar antes de guardar.
- **RF-26.6** El número de metas al día desde el que la app sugiere empezar con menos (RF-03.4) se elige en Ajustes, de 3 a 12. Nunca impide guardar.

### RF-27 Metas de X veces por semana

Como persona, quiero metas como «correr 3 veces por semana» sin fijar los días.

- **RF-27.1** En lugar de días, una meta puede pedir de 1 a 6 veces por semana. La semana va de lunes a domingo.
- **RF-27.2** Hoy la muestra cada día con su avance («1 de 3 esta semana»). Al completarla, pasa a un grupo aparte y se puede seguir marcando.
- **RF-27.3** Su racha se cuenta en semanas completas. La semana actual, sin completar, no la rompe.
- **RF-27.4** Si por descansos, «hoy no puedo», pausas o la fecha de creación quedan menos días disponibles que veces, la semana pide solo los disponibles. Si no queda ninguno, no cuenta.
- **RF-27.5** Nunca entra en rescate, no cuenta como pendiente en el aviso de noche y no impide un «día de sol».
- **RF-27.6** Cada día cumplido suma para la planta, los logros y los retos, igual que en las demás metas.
- **RF-27.7** Cambiar entre días fijos y veces por semana se aplica desde el lunes siguiente, sin modificar lo anterior.

**Ejemplo:** una meta pide 3 veces por semana. Se cumplió 3 veces la semana antepasada y 4 la pasada; esta va 1. La racha es de 2 semanas.

### RF-28 Hábitos para dejar

Como persona, quiero dejar un hábito y ver los días que lo logro.

- **RF-28.1** Una meta puede ser «para dejar». Hoy la muestra con el botón «Hoy lo logré».
- **RF-28.2** Un día sin marcar queda neutro. La app no supone que se falló ni que se logró.
- **RF-28.3** El detalle muestra primero el total de días logrados y después la racha.
- **RF-28.4** No admite cantidad, duración ni versión mínima, y no entra en rescate.
- **RF-28.5** Al crearla, un texto breve recuerda que dejar alcohol, medicinas u otras sustancias conviene hacerlo con un profesional. Se muestra siempre, sin analizar lo que escribe la persona.

### RF-29 Subir poco a poco

- **RF-29.1** Una meta con cantidad o duración puede tener un valor final y un aumento: «de 10 a 30 minutos, de 5 en 5».
- **RF-29.2** Tras 7 días cumplidos con el valor actual, la app propone subir. Solo cambia si la persona acepta.
- **RF-29.3** Si dice «Ahora no», la propuesta vuelve después de otros 7 días cumplidos.
- **RF-29.4** Se puede bajar en cualquier momento, sin perder la racha. El cambio no modifica los días anteriores (RF-20.6).
- **RF-29.5** Al llegar al valor final hay una celebración y no se propone más.

### RF-30 Metas grandes

Como persona, quiero dividir algo grande en pasos y saber cuál sigue.

- **RF-30.1** Una meta grande tiene nombre, de 1 a 30 pasos y, si se quiere, área, porqué y fecha final.
- **RF-30.2** Los pasos se marcan, editan, ordenan y eliminan. La app muestra «3 de 8» y cuál sigue.
- **RF-30.3** Un paso puede tener fecha. Ese día aparece en Hoy junto a las tareas sueltas.
- **RF-30.4** Si pasa la fecha final, la app ofrece cambiarla o quitarla, sin decir que se venció.
- **RF-30.5** Al marcar el último paso, la app pregunta si está terminada. Al aceptar, la celebra y la agrega a «Lo logré».
- **RF-30.6** Los pasos no tienen racha y no suman para la planta.

### RF-31 Tareas sueltas, fechas especiales y plan de mañana

- **RF-31.1** Una tarea suelta tiene un texto de hasta 120 caracteres y una fecha opcional. Sin fecha, queda en «Algún día».
- **RF-31.2** Hoy muestra las tareas del día debajo de las metas. No tienen racha, no suman para la planta y no impiden un «día de sol».
- **RF-31.3** Una tarea sin hacer pasa al día siguiente, sin indicar que está atrasada.
- **RF-31.4** Una fecha especial tiene nombre y día, y puede repetirse cada año. Hoy la muestra ese día.
- **RF-31.5** Se puede pedir un recuerdo el mismo día, 1 día antes o 7 días antes. Llega con el aviso de mañana y sigue las reglas de privacidad de RF-06.8.
- **RF-31.6** «Preparar mañana» muestra las metas y tareas del día siguiente. Permite elegir hasta 3 para que vayan primero y agregar tareas.
- **RF-31.7** Esa elección vale solo ese día. El rescate sigue yendo antes, y después lo elegido y las importantes.

### RF-32 Nota del día, ánimo y motivos

Como persona, quiero anotar cómo me fue en pocos segundos.

- **RF-32.1** Cada fecha admite una nota de hasta 500 caracteres y un ánimo entre cinco. Ambos son opcionales e independientes.
- **RF-32.2** Los cinco ánimos tienen dibujo y nombre. Ninguno se presenta como malo, y Sol no se entristece (RF-15.2).
- **RF-32.3** Se pueden escribir, cambiar y borrar hoy y los 6 días anteriores. Lo anterior se puede leer y borrar.
- **RF-32.4** Al usar «Hoy no puedo» se puede elegir un motivo: sin tiempo, cansancio, salud, lo olvidé u otro con texto de hasta 120 caracteres. Se puede cerrar sin elegir.
- **RF-32.5** La app nunca pide una nota, un ánimo ni un motivo por un día sin cumplir.
- **RF-32.6** Notas, ánimos y motivos no aparecen en ningún aviso.

### RF-33 Entender cómo voy

- **RF-33.1** El detalle de una meta muestra la franja de dos horas en la que más se cumple, cuando hay 10 días o más con hora. Con menos, no muestra nada.
- **RF-33.2** La hora se guarda solo al marcar el día de hoy, como hora local, nunca al corregir otro día.
- **RF-33.3** «Tu mes» compara con el mes anterior: días cumplidos y «días de sol». Si el mes está en curso, compara hasta el mismo día.
- **RF-33.4** Si hubo menos que el mes anterior, muestra los números sin rojo, flechas ni comentarios.
- **RF-33.5** La revisión del mes reúne lo cumplido, la meta más constante, los ánimos y las notas. Termina con dos preguntas opcionales: «¿Qué te ayudó?» y «¿Qué quieres cambiar?».
- **RF-33.6** La revisión se ofrece en Hoy los primeros 7 días del mes siguiente, una sola vez, y siempre se puede abrir desde «Tu mes».
- **RF-33.7** Todo se calcula en el teléfono y funciona sin internet.

### RF-34 Recuerdos

- **RF-34.1** La persona puede escribir una carta de hasta 2000 caracteres y elegir cuándo abrirla, de 7 días a 5 años después.
- **RF-34.2** Hasta esa fecha, la app muestra que existe y cuándo se abre, pero no su texto. Se puede eliminar, no editar.
- **RF-34.3** Al llegar el día, Hoy la ofrece. Se abre con un toque y queda guardada.
- **RF-34.4** «Lo logré» reúne lo que la persona agrega a mano, con texto y fecha, y las metas grandes terminadas.
- **RF-34.5** El resumen del año muestra días cumplidos, «días de sol», mejor racha, logros, metas grandes terminadas y «Lo logré».
- **RF-34.6** Se ofrece en Hoy desde el 26 de diciembre hasta el 15 de enero, y siempre se puede abrir desde «Tu mes». No se publica ni se comparte.

## Cambios a las versiones anteriores

| Requisito | Cambio |
| --- | --- |
| RF-03.2 | Una meta tiene días de la semana o veces por semana |
| RF-03.4 | El límite de 6 metas pasa a ser elegible |
| RF-04.1 | Hoy agrega, solo si existen, tareas, pasos con fecha y fechas especiales |
| RF-05 | La racha de una meta semanal se cuenta en semanas |
| RF-06 | El aviso de mañana puede incluir fechas especiales. Una pausa cuenta como día no programado |
| RF-14.2 | Las metas semanales, tareas y pasos no impiden un «día de sol» |
| RF-16.2 | «Hoy no puedo» ofrece un motivo opcional |
| RF-17.2 | El porcentaje de una meta semanal es veces cumplidas entre veces pedidas, con un máximo de 100 % por semana |
| RF-22.1 | Lo elegido en «Preparar mañana» va antes que las importantes, solo ese día |

## Requisitos no funcionales

Siguen vigentes los RNF-01 a RNF-12. Se agregan:

| ID | Requisito | Cómo se comprueba |
| --- | --- | --- |
| RNF-13 | Al instalar la versión 3 encima de la 2 no se pierde nada, tampoco los cambios sin enviar | Prueba de migración con una base de la app 13 |
| RNF-14 | La app 13 sigue funcionando con el servidor nuevo y no borra datos de la versión 3 | Prueba con las operaciones de la app 13 |
| RNF-15 | Ningún registro del servidor contiene notas, ánimos, motivos, cartas, tareas, pasos, áreas ni nombres de fechas especiales | Prueba automática y revisión |
| RNF-16 | Sin usar lo nuevo, Hoy se ve igual y abre igual de rápido que en la versión 2 | Imágenes de referencia sin cambios y la medida de RNF-01 |
| RNF-17 | «Mis metas» busca entre 200 metas en menos de 100 ms | Prueba automática |

## Pantallas

| Pantalla | Cambio |
| --- | --- |
| Hoy | Tareas y pasos del día, fecha especial, grupo de semanales completas, acceso a la nota y a «Preparar mañana» |
| Formulario de meta | Plantilla, área, veces por semana, «para dejar» y subir poco a poco |
| Detalle de meta | Pausa, área, mejor hora y motivos |
| Tu mes | Filtro por área, comparación, revisión y resumen del año |
| Mis metas (nueva) | Buscador, filtros, pausadas y metas grandes |
| Meta grande (nueva) | Pasos, fecha final y avance |
| Preparar mañana (nueva) | Hasta 3 elegidas y tareas |
| Recuerdos (nueva) | Notas, cartas y «Lo logré» |
| Ajustes | Áreas, límite de metas y fechas especiales |

## Textos de referencia

| Situación | Texto |
| --- | --- |
| Pausar | «La guardamos para cuando vuelvas.» |
| Semana completa | «¡Semana completa! Lo que sumes ahora es extra.» |
| Hábito para dejar | «Un día a la vez.» |
| Subir poco a poco | «Llevas 7 días con 10 minutos. ¿Probamos 15?» |
| Fecha final pasada | «¿Le damos más tiempo?» |
| Nota del día | «¿Cómo estuvo hoy?» |
| Carta cerrada | «Te espera el 31 de diciembre.» |
| Buscador sin resultados | «No encontré metas con esas palabras.» |

## Entrega por partes

Cada parte termina con su propio APK, y la persona lo prueba antes de seguir.

| Parte | Contenido | Por qué en este orden |
| --- | --- | --- |
| 3.0 | Áreas, buscador, pausa, plantillas y límite (RF-25, RF-26), migración (RNF-13, RNF-14) | Ordena lo que ya existe. La pausa cambia la regla de «le toca», base de lo demás |
| 3.1 | Veces por semana, hábitos para dejar y subir poco a poco (RF-27 a RF-29) | Cambia la racha; conviene probarlo aparte |
| 3.2 | Metas grandes, tareas, fechas y plan de mañana (RF-30, RF-31) | Agrega cosas a Hoy que no son metas |
| 3.3 | Notas, ánimo, motivos y revisión del mes (RF-32, RF-33) | Usa las reglas de las partes anteriores |
| 3.4 | Recuerdos (RF-34) | Reúne datos de todas las partes |

## Decisiones y supuestos

### Decisiones

La persona aprobó P-32 a P-38 el 2026-12-31.

| ID | Tema | Decisión |
| --- | --- | --- |
| P-32 | Partes | Las cinco, una por una y en el orden de la tabla |
| P-33 | Metas semanales | Racha en semanas, sin rescate y sin impedir el «día de sol» |
| P-34 | Hábitos para dejar | La persona marca cada día logrado; un día sin marcar queda neutro |
| P-35 | Tareas y pasos | No suman para la planta, la racha ni el «día de sol»: la planta sigue contando hábitos |
| P-36 | Dónde se guardan notas, ánimos, motivos y cartas | En la cuenta, para no perderlos al cambiar de teléfono. Viajan cifrados, pero quien administra el servidor puede leerlos en la base; la política de privacidad lo dirá |
| P-37 | IA | No recibe nada de lo nuevo. Sol sigue viendo solo lo de P-25, P-29 y S-102 |
| P-38 | Lo que falta de la versión 2 | La lista del teléfono (T138 y T161) se iba a completar antes de publicar la parte 3.0. El 2026-12-31 la persona pidió publicarla sin esperar: la lista sigue pendiente y se prueba con la 3.0 |

### Supuestos

Se aplicarán si la persona no dice lo contrario.

- **S-105** Todo lo nuevo se sincroniza entre teléfonos, salvo los filtros. La mejor hora, la comparación, la revisión y el resumen del año se calculan. De la revisión se guardan solo las dos respuestas, de hasta 500 caracteres cada una.
- **S-106** Al instalar la versión 3, las metas quedan sin área. La app no las clasifica por su cuenta.
- **S-107** La app 13 entiende las pausas. Una meta semanal la muestra como de todos los días, con su racha en días, y no muestra tareas, metas grandes ni notas. Se corrige al actualizar la app.
- **S-108** Una meta en pausa se puede reanudar, editar y borrar. No aparece en Hoy, y su reto sigue activo sin sumar.
- **S-109** Una meta semanal puede tener cantidad o duración: cada día que se completa cuenta como una vez.
- **S-110** Si dos teléfonos sin internet cambian la nota del mismo día, no se pierde ninguna: la app muestra las dos y la persona elige.
- **S-111** Las tareas hechas se ven hasta terminar el día y luego quedan 30 días en «Hechas». Las metas grandes terminadas no se eliminan solas.
- **S-112** Una fecha especial del 29 de febrero aparece el 28 en los años no bisiestos.
- **S-113** La carta cerrada es una promesa de la app, no una protección: su texto está en la cuenta.
- **S-114** Borrar la cuenta elimina también todo lo nuevo (RF-01.6), y la política de privacidad se actualiza antes de publicar la parte 3.3.
- **S-115** Al instalar la versión 3 no hay horas guardadas: la mejor hora aparece después de 10 días nuevos.
- **S-116** El orden aceptado con la IA para hoy (RF-23.6) manda sobre lo elegido en «Preparar mañana», porque es más reciente.
- **S-117** El recuerdo de una fecha especial llega con el aviso de mañana, también en un día sin metas. Si ese aviso está apagado, no llega, y la app lo dice al crearlo.
- **S-118** El aviso de mañana cuenta una meta semanal mientras falten veces esa semana; el de noche, no (RF-27.5).
- **S-119** Cambiar los días de una meta en pausa la reanuda. También ocurre si se hace desde la app 13.
- **S-120** De la hora de cumplimiento se guarda solo la hora, sin minutos: alcanza para la franja de RF-33.1 y dice menos de la persona.
- **S-121** Las metas en pausa no se envían a la IA. De una meta semanal se envían los días cumplidos, sin contar los demás como fallados. Un hábito para dejar no entra en «Ordenar mi día».
- **S-122** Dos teléfonos sin internet pueden superar juntos las 12 áreas o los 30 pasos. Se muestran todos y la app no deja agregar hasta bajar del límite, como en S-78.
- **S-123** Si la meta ya se cumplió hoy, la pausa empieza mañana, para que el día de hoy cuente. Lo mismo que S-26 hace al borrar.
- **S-124** Diseño de la parte 3.0, aprobado por la persona. «Mis metas» se abre desde Hoy, con un ícono junto al de Ajustes. Al crear una meta, el área está a la vista, antes de los días. Áreas, «Pausar todas» y el límite de metas están en Ajustes.
- **S-125** El límite de metas al día vive en el teléfono, como la frase del día, y empieza en 6. Las plantillas de un área que se quitó siguen disponibles, sin área.
- **S-126** El cambio de ritmo de RF-27.7 también espera al lunes si solo cambia el número de veces, para no partir la semana. Se aplica el mismo día si la meta se creó hoy o está en pausa. Pausar conserva el ritmo elegido, aunque aún no haya empezado.
- **S-127** Al cambiar entre días fijos y veces por semana, la racha vuelve a empezar en la otra unidad. La mejor racha mira solo los tramos con el ritmo actual. El total de días cumplidos no cambia.
- **S-128** Un hábito para dejar sin marcar cuenta en los dos avisos, porque la noche es cuando se sabe si se logró. Como es neutro, no impide un «día de sol» ni tiene porcentaje en «Tu mes». Su racha son los días marcados seguidos: uno sin marcar la termina, sin mostrarlo como un fallo.
- **S-129** En «Tu mes», una meta de veces por semana cuenta las veces que pedía cada semana; lo que pase de ahí se ve en la rueda y no sube el porcentaje. La semana actual cuenta solo lo cumplido, como hoy en S-52. A la IA no se le dice cuántas veces por semana pide ni que es un hábito para dejar: P-25 no lo incluye.
- **S-130** Para proponer subir cuentan los días hechos con el valor actual, no los de versión mínima: proponer más después de una semana difícil sería lo contrario de ayudar. Al aceptar, el nuevo valor vale desde hoy. Una meta en pausa no recibe propuestas. Al aceptar el valor final se celebra y la subida termina.
- **S-131** Diseño de la parte 3.1, aprobado por la persona el 2027-01-01 junto con S-128 y S-130. El formulario empieza por «Hacer algo» o «Dejar algo», y «¿Cuándo?» elige entre días fijos y veces por semana; al dejar algo solo hay días fijos. La propuesta de subir aparece en Hoy, dentro de la meta. El detalle muestra el avance de la semana, el total de días logrados o la subida, según la meta.
- **S-132** Una tarea o un paso con fecha se ve en Hoy desde ese día hasta hacerse, y hecho, hasta terminar el día en que se marcó. Sin fecha no aparece en Hoy. En los días anteriores solo se ve lo que se hizo ese día.
- **S-133** Solo se termina una meta grande con todos sus pasos hechos. Agregarle un paso o desmarcar uno la vuelve a poner en marcha. Siempre le queda al menos un paso. Eliminarla no tiene vuelta atrás: se van también sus pasos, y un cambio que llegue después de otro teléfono se descarta.
- **S-134** Ordenar un paso cambia solo ese paso, para no deshacer lo que otro teléfono marcó en los demás.
- **S-135** El recuerdo de una fecha especial se programa con un año de antelación, no con 14 días: llega aunque la persona no abra la app, no tenga metas o las tenga en pausa. En un aviso sin nombres se dice solo que hay una fecha especial.
- **S-136** Diseño de la parte 3.2, aprobado por la persona el 2027-01-01. «+» pregunta primero qué agregar: meta, tarea, meta grande o fecha especial. «Planes» es una pestaña de «Mis metas», con las metas grandes terminadas al final; pasan también a «Lo logré» cuando exista, en la parte 3.4. Los pasos se ordenan con el lápiz, que guarda juntos el nombre, el orden y lo que se quitó; la fecha de un paso se pone al tocarlo.
- **S-137** Al terminar una meta grande sin desmarcar nada se celebra una sola vez. Volver a ponerla en marcha y terminarla otra vez la celebra de nuevo.
- **S-138** En Hoy, la entrada a «Preparar mañana» se ve solo si la persona ya usa los planes, para cumplir RNF-16. En «Planes» está siempre. En un día de descanso no se ofrece en Hoy.
- **S-139** Lo elegido va en «Lo primero», en el orden en que se eligió; una meta en rescate se queda arriba, y una tarea hecha no cambia de sitio. Si hay un orden aceptado con la IA, «Lo primero» no aparece y las tareas quedan en su sección (S-116).
- **S-140** En un día anterior, las tareas hechas solo se leen: desmarcarlas ahí las haría saltar a hoy.
- **S-141** Una fecha especial que no se repite y ya pasó sigue en «Planes», al final, hasta que la persona la elimine.
- **S-142** La meta más constante es la de mayor porcentaje del mes entre las que tuvieron 4 días o veces por cumplir; con menos, un 100 % diría muy poco. Un hábito para dejar no tiene porcentaje y no entra.
- **S-143** La comparación con el mes anterior aparece solo si entonces ya había alguna meta en los días que se comparan. La revisión de un mes sin nada cumplido ni anotado no se ofrece en Hoy, pero se puede abrir desde «Tu mes».
- **S-144** Si la mejor hora empata, se muestra la franja que empieza más temprano.
- **S-145** Si un teléfono borró la nota de un día y el otro la cambió, queda la que tiene algo escrito, sin preguntar. Mientras haya dos versiones por elegir, cerrar la sesión avisa como con los cambios sin enviar: la de este teléfono no está en la cuenta.
- **S-146** Diseño de la 3.3 aprobado el 1 de enero de 2027. Los ánimos se llaman Radiante, Feliz, En calma, Con cansancio y Un día duro: no dependen del género, y en el último Sol acompaña con un corazón.
- **S-147** La nota, el ánimo y «Preparar mañana» se juntan en «Cerrar el día». En Hoy se ve solo si la persona ya usa los planes o las notas (amplía S-138); la primera nota se escribe desde el día en «Tu mes». Un día de descanso también se puede cerrar, sin «Preparar mañana». Si una nota tiene dos versiones, ese acceso lleva primero a elegir.
- **S-148** El motivo se ofrece en una hoja al usar «Hoy no puedo». El día ya quedó guardado: cerrarla sin elegir no cambia nada. Al corregir un día anterior no se pregunta.
- **S-149** Hoy muestra una sola oferta a la vez. Si varias metas pueden subir, se pregunta por la primera y las demás esperan. La revisión del mes deja de ofrecerse al tocar «Ver» o «Ahora no», en ese teléfono.
- **S-150** «Lo logré» no pide una fecha futura ni repite las metas grandes terminadas: se muestran juntas, de la más reciente a la más antigua, y cada una se elimina donde se creó.
- **S-151** La mejor racha del año es la más larga de una sola meta, desde 2 días o semanas seguidas, contando solo los de ese año. Una racha en semanas se compara por los días que abarca. El resumen no incluye las metas de «Borradas», igual que «Tu mes».
- **S-152** El resumen del año se ofrece una vez por año y por teléfono. Un año sin nada cumplido ni logrado no se ofrece, pero se puede abrir. Cinco años después de un 29 de febrero, una carta se puede abrir como máximo el 28.
- **S-153** La persona aprobó el diseño de la 3.4 el 2027-01-01. A «Recuerdos» se entra al final de «Tu mes», también cuando no hay metas, y Hoy no cambia para quien no lo use.
- **S-154** Hoy muestra una sola oferta, en este orden: carta, revisión del mes, resumen del año y subir poco a poco. La carta se queda hasta abrirla; las demás se ofrecen una vez.
- **S-155** Una carta se ofrece para dentro de 1 mes, 6 meses, 1 año u otra fecha, con 6 meses ya elegido. Si ese mes no tiene el mismo día, vale su último día. Borrarla pide confirmar, y salir con una carta a medio escribir también.
- **S-156** «Tu mes» abre el resumen del año que se mira. En el mes de enero en curso abre el del año anterior, si entonces había metas. Hasta el 25 de diciembre dice «Así va tu 2027»; después, «Así fue tu 2027».
- **S-157** Excepción a S-35, pedida por la persona el 2027-01-01: el `README.md` enlaza su portafolio, que ya es público, para descargar la app. La dirección del servidor de la app y los accesos siguen sin escribirse aquí. El código se publica con licencia MIT.

## Siguiente paso

El diseño técnico está en `plan.md`, `data-model.md` y `contracts/schema.graphqls`; el trabajo, en `tasks.md`. Todo está aprobado; las partes se hacen de una en una.
