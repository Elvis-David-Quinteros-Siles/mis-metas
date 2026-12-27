# Especificación: versión 1

**Estado:** avance en `tasks.md` · **Fecha:** 2026-12-25 · **Origen:** `docs/especificacion.md` · **Plataforma:** solo Android

## Producto

**Problema:** la persona se propone metas, pero se le olvidan durante el día.

**Respuesta:** avisos en el teléfono, metas unidas a rutinas y una versión mínima para los días difíciles. El uso normal toma unos 10 segundos: abrir, marcar y cerrar.

### Alcance

Cuenta con correo y contraseña o con Google · guía de inicio con 3 preguntas · pantalla Hoy · crear, editar, borrar y recuperar metas · rutina, porqué, foto y versión mínima · racha y últimos 7 días · avisos de mañana y noche · IA para crear y mejorar metas · uso sin internet y sincronización.

### Fuera de alcance

- Planta, logros, retos, premios, áreas, metas grandes, notas, chat con IA, voz, widget y metas compartidas
- iOS, web y escritorio
- Entrar con Apple, GitHub o Facebook
- Todo lo que aparece en «Versiones siguientes» del documento de origen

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

## Requisitos funcionales

Cada criterio tiene un identificador (`RF-04.2`) para enlazarlo con su prueba.

### RF-01 Cuenta y sesión

Como persona, quiero una cuenta para no perder mis metas si cambio de teléfono.

- **RF-01.1** Cuando la persona se registra con un correo válido y una contraseña de 10 o más caracteres, el sistema crea la cuenta e inicia la sesión.
- **RF-01.2** Si el correo o la contraseña son incorrectos, el mensaje es el mismo en ambos casos.
- **RF-01.3** Cuando vence el token de acceso, la app lo renueva sin interrumpir a la persona.
- **RF-01.4** Si la renovación es rechazada, la app pide iniciar sesión y conserva los cambios sin sincronizar.
- **RF-01.5** Al cerrar sesión, se revoca la sesión y se borran los datos locales. Si hay cambios pendientes, la app avisa antes. Sin internet, la revocación se envía al reconectar.
- **RF-01.6** La persona puede borrar su cuenta, sus metas y sus fotos desde Ajustes.
- **RF-01.7** Repetir el token de renovación inmediatamente anterior dentro de 30 segundos no cierra la sesión. Pasado ese tiempo, reutilizarlo revoca toda su familia.
- **RF-01.8** La persona puede entrar con su cuenta de Google. Si es la primera vez, el sistema crea la cuenta. Cualquiera puede hacerlo.
- **RF-01.9** Si el correo de Google ya tiene una cuenta con contraseña, la app la pide una vez antes de unirlas. Después se entra de las dos formas.
- **RF-01.10** Quien entró con Google confirma con Google para borrar su cuenta.

### RF-02 Guía de inicio

Como persona nueva, quiero empezar rápido sin aprender a usar la app.

- **RF-02.1** La primera vez, la app pregunta qué quiere lograr, por qué y en qué momento tiene tiempo.
- **RF-02.2** Al terminar, propone de 1 a 3 metas que se pueden editar, aceptar o rechazar.
- **RF-02.3** Sin internet o sin IA, ofrece plantillas locales en lugar de propuestas.
- **RF-02.4** La guía se puede saltar en cualquier paso.

### RF-03 Crear y editar metas

- **RF-03.1** El texto es obligatorio y admite hasta 120 caracteres.
- **RF-03.2** Se elige al menos un día de la semana. Por defecto están los siete.
- **RF-03.3** El momento es opcional y se elige debajo de los días. Rutina, porqué, versión mínima y foto son opcionales y aparecen en «Más detalles» (S-56).
- **RF-03.4** Si un día llega a 6 metas o más, la app sugiere empezar con menos, pero permite guardar.
- **RF-03.5** Cambiar los días de una meta no modifica los registros anteriores.

### RF-04 Pantalla Hoy

- **RF-04.1** Muestra las metas programadas para la fecha local, agrupadas por momento.
- **RF-04.2** Un toque marca o desmarca. La respuesta visual aparece en menos de 100 ms, con o sin internet.
- **RF-04.3** Al mantener presionada una meta, se puede registrar la versión mínima.
- **RF-04.4** Las metas en rescate aparecen primero, con el texto «Retomémosla hoy».
- **RF-04.5** Se pueden corregir los 6 días anteriores, pero no marcar días futuros.
- **RF-04.6** A medianoche, hora local, la lista pasa al nuevo día.

### RF-05 Racha

- **RF-05.1** Solo cuentan los días en que la meta estaba programada.
- **RF-05.2** Cumplir la versión mínima cuenta igual que cumplir la meta.
- **RF-05.3** El día de hoy sin marcar no rompe la racha.
- **RF-05.4** Un día programado anterior sin marcar termina la racha.
- **RF-05.5** Un cambio de días programados se aplica desde la fecha del cambio.
- **RF-05.6** Los días que una meta pasa en «Borradas» no cuentan como programados.

**Ejemplo:** una meta es lunes, miércoles y viernes. Si se cumplió lunes y miércoles y hoy es viernes sin marcar, la racha es 2.

### RF-06 Avisos

- **RF-06.1** Hay un aviso de mañana y otro de noche, a las 7:40 y 20:40 por defecto. Cada uno se puede cambiar o apagar.
- **RF-06.2** La app explica para qué sirven los avisos antes de pedir el permiso.
- **RF-06.3** El aviso de noche no aparece si todas las metas del día están cumplidas.
- **RF-06.4** Los avisos funcionan sin internet y siguen activos después de reiniciar el teléfono.
- **RF-06.5** Tocar un aviso abre la pantalla Hoy.
- **RF-06.6** Si el permiso fue rechazado, la app funciona igual y Ajustes explica cómo activarlo.
- **RF-06.7** La persona puede activar «Hora exacta» en Ajustes. La app explica antes el permiso especial. Por defecto está apagada.
- **RF-06.8** El aviso dice cuántas metas hay, pero no cuáles. La persona puede activar que se muestren en la pantalla bloqueada.
- **RF-06.9** Si la app no se abre en 14 días, los avisos activos continúan cada día con un texto general, sin cantidad de metas.

### RF-07 Fotos

- **RF-07.1** La persona elige una foto de la galería o la toma con la cámara.
- **RF-07.2** La app la reduce a 1600 px por lado y elimina la ubicación y los demás metadatos.
- **RF-07.3** El servidor acepta JPEG, PNG y WebP de hasta 5 MB y comprueba el contenido real del archivo.
- **RF-07.4** Sin internet, la foto se ve de inmediato y se sube después.
- **RF-07.5** Nadie más puede abrir la foto, aunque conozca su dirección.

### RF-08 Borrar y recuperar

- **RF-08.1** Al borrar una meta, aparece «Deshacer» durante 8 segundos.
- **RF-08.2** La meta queda en «Borradas» durante 30 días, con su historial.
- **RF-08.3** Después de 30 días, el servidor elimina la meta, sus registros y su foto.

### RF-09 IA para crear metas

- **RF-09.1** La persona escribe un deseo, como «quiero aprender inglés», y recibe de 1 a 3 metas diarias concretas.
- **RF-09.2** Cada propuesta trae texto, días, momento, rutina y versión mínima.
- **RF-09.3** Nada se guarda hasta tocar «Agregar».
- **RF-09.4** Si la IA falla o tarda más de 20 segundos, se ofrece reintentar o escribir la meta a mano.
- **RF-09.5** Ante un deseo peligroso no se proponen metas: se muestra un mensaje de apoyo que sugiere hablar con alguien de confianza o un profesional. *(Tomado de la sección «IA» del documento de origen.)*

### RF-10 IA para mejorar una meta

- **RF-10.1** Desde el formulario, «Mejorar con IA» propone una versión más concreta y muestra la original al lado.
- **RF-10.2** La persona elige usarla o conservar la original.
- **RF-10.3** Hay un límite de 20 consultas de IA por persona al día, configurable en el servidor.

### RF-11 Regreso después de faltar

- **RF-11.1** Si pasaron 3 días o más desde la última apertura de la app, la persona ve «Qué bueno verte. Empecemos con una» y una sola meta sugerida.
- **RF-11.2** Nunca se muestra una lista de días fallados al abrir la app.

### RF-12 Sincronización

- **RF-12.1** Todo lo hecho sin internet se envía al volver la conexión, sin duplicados.
- **RF-12.2** Un cambio en un teléfono aparece en otro al abrir la app con internet.
- **RF-12.3** Un indicador discreto muestra si hay cambios pendientes.

### RF-13 Tema

- **RF-13.1** En Ajustes se elige tema claro, oscuro o el del teléfono. Por defecto se usa el del teléfono.
- **RF-13.2** La elección se guarda solo en ese teléfono.

### RF-14 Tu mes

Como persona, quiero ver el mes completo para saber cómo me fue. · P-17

- **RF-14.1** Una rueda muestra un anillo por meta y un sector por día del mes. Lo cumplido se ve pintado y la versión mínima, distinta. Un día sin cumplir se ve neutro.
- **RF-14.2** Muestra cuántas metas se cumplieron y los «días de sol»: los días en que se cumplió todo lo programado.
- **RF-14.3** Se puede ver por día o por meta, y pasar a los meses anteriores. No se muestran meses futuros.
- **RF-14.4** La rueda muestra hasta 8 metas; el resto aparece en la lista.
- **RF-14.5** Funciona sin internet, y todo lo que muestra la rueda está también en texto.

### RF-15 Sol, el personaje

Como persona, quiero que la app me acompañe con alegría. · P-18

- **RF-15.1** Sol aparece en las pantallas con paisaje y su ánimo depende de lo que pasa: duerme sin metas cumplidas, despierta con la primera y celebra al cumplir todas.
- **RF-15.2** Sol nunca se muestra triste ni enojado, tampoco cuando hay un error.
- **RF-15.3** En Hoy, Sol sube con cada meta cumplida, el cielo aclara y una frase breve acompaña el avance del día.
- **RF-15.4** Al escribir el correo, Sol lo sigue con la mirada. Al escribir la contraseña se tapa los ojos, y espía si la persona la muestra.
- **RF-15.5** Al crear la cuenta se ve cuántos caracteres le faltan a la contraseña.
- **RF-15.6** Ninguna animación obliga a esperar, y todas se apagan si el teléfono pide reducir el movimiento.
- **RF-15.7** El icono de la app en el teléfono es Sol asomado detrás de las colinas, y admite los iconos temáticos de Android 13.

## Requisitos no funcionales

| ID | Requisito | Cómo se comprueba |
| --- | --- | --- |
| RNF-01 | La pantalla Hoy abre en menos de 2 s en un Android de gama media | Medición en modo profile |
| RNF-02 | Las consultas GraphQL sin IA responden en menos de 300 ms en el percentil 95 | Prueba de carga con 50 usuarios |
| RNF-03 | Contraste WCAG AA, lector de pantalla y texto al 200 % | Pruebas de accesibilidad y revisión manual |
| RNF-04 | Dominio con al menos 90 % de cobertura | Reporte de cobertura en CI |
| RNF-05 | Ningún registro contiene contraseñas, tokens, textos de metas ni correos | Prueba automática y revisión |
| RNF-06 | Android 8 o superior, si la versión de Flutter lo permite. No se compila para iOS | Compilación en CI |
| RNF-07 | Textos en archivos de idioma, con español por defecto | Sin textos fijos en los widgets |
| RNF-08 | Cada cambio en `main` que pasa la CI publica la imagen del servidor en Docker Hub y deja un APK descargable en GitHub | Ejecución de CD, imagen etiquetada con el commit |

## Pantallas

| Pantalla | Contenido | Estados especiales |
| --- | --- | --- |
| Bienvenida | Ilustración, crear cuenta e iniciar sesión | Sin conexión |
| Guía de inicio | 3 preguntas y metas propuestas | Sin IA: plantillas |
| Hoy | Amanecer, 7 días, metas por momento y botón para agregar | Sin metas, todo cumplido, regreso |
| Formulario de meta | Texto, días, «Más detalles» y «Mejorar con IA» | Errores junto al campo |
| Detalle de meta | Foto, porqué, racha y últimos 30 días | Sin foto, sin historial |
| Ajustes | Avisos, tema, borradas, sesión y cuenta | Permiso rechazado |

## Textos de referencia

| Situación | Texto |
| --- | --- |
| Sin metas | «El sol espera tu primera meta» |
| Todo cumplido | «¡Día de sol!» y «¡Lo lograste! Disfruta tu día» |
| Rescate | «Retomémosla hoy. ¿Probamos la versión corta?» |
| Sin internet | «Sin conexión. Tus cambios están guardados aquí.» |
| IA no disponible | «No pude ayudarte ahora. Puedes escribir la meta tú mismo.» |

## Decisiones y supuestos

### Decisiones aprobadas

La persona aprobó las 13 propuestas el 2026-12-25. Donde difieren de `docs/especificacion.md`, manda este archivo.

| ID | Tema | Decisión |
| --- | --- | --- |
| P-01 | Herramientas | Flutter 3.50 en otra carpeta, sin tocar `C:\flutter` (3.47.4), y JDK 25 |
| P-02 | Repositorio y CI | GitHub con GitHub Actions. Público por el momento, por decisión de la persona |
| P-03 | Renovación repetida | Se tolera el token inmediatamente anterior durante 30 s; después, se revoca la familia (RF-01.7) |
| P-04 | Cierre de sesión | `/auth/logout` recibe el token de renovación. Sin internet, la revocación se envía al reconectar (RF-01.5) |
| P-05 | Correo | En desarrollo se acepta que el registro revele si un correo existe, con límite de intentos. Antes de publicar se resuelven eso, la verificación del correo y la recuperación de contraseña |
| P-06 | Racha y rescate | Se calculan solo en la app |
| P-07 | Operaciones aplicadas | Guardan solo tipo, id y revisión, sin textos |
| P-08 | Días en «Borradas» | No cuentan como programados (RF-05.6) |
| P-09 | Elementos sin requisito | Se agregan tema (RF-13), hora exacta (RF-06.7) y pantalla bloqueada (RF-06.8). Se quitan la miniatura y `position`: el orden es el de creación |
| P-10 | Regreso | Se cuenta desde la última apertura de la app en ese teléfono (RF-11.1) |
| P-11 | Avisos después de 14 días | Un aviso diario general, sin cantidad de metas (RF-06.9) |
| P-12 | Preferencias del aviso | Privacidad y hora exacta se guardan solo en el teléfono |
| P-13 | Deseos peligrosos | `supportMessage` en `SuggestionPayload` |
| P-14 | Entrega continua | GitHub, Docker Hub, CI y CD, a pedido de la persona (RNF-08). Repositorio e imagen (`elvisdavid10/mis-metas-backend`) públicos por el momento: ningún secreto ni dato personal puede llegar a ellos. El despliegue en un servidor espera a que se elija dónde, antes de la Fase 5 |
| P-15 | Entrar con Google | Pedido por la persona el 2026-12-26 y abierto a cualquiera (RF-01.8 a RF-01.10). GitHub y Facebook quedan fuera |
| P-17 | Vista del mes | «Tu mes» (RF-14) pasa de la versión 2 a la 1, pedida por la persona el 2026-12-26 a partir de un calendario circular de papel |
| P-18 | Diseño con Sol | Diseño animado con el personaje Sol en todas las pantallas (RF-15), aprobado el 2026-12-26. Se hace en tres partes: acceso y Hoy; «Tu mes»; las demás pantallas |
| P-19 | Icono de la app | Icono propio en lugar del de Flutter, pedido el 2026-12-26 (RF-15.7) |
| P-16 | Proveedor de la IA | Groq, elegido por la persona el 2026-12-26, en lugar de la API de Claude. Modelo `openai/gpt-oss-120b`. El nivel gratis de Groq se comparte entre todas las cuentas: al agotarse, la app ofrece las plantillas |

### Supuestos

Se aplicarán si la persona no dice lo contrario.

**Metas, racha y pantalla Hoy**

- **S-01** El rescate mira los dos últimos días programados anteriores a hoy. Termina al marcar hoy, completa o mínima.
- **S-02** «Versión mínima» y «¿Probamos la versión corta?» solo aparecen si la meta tiene una escrita. Si no, el texto es «Retomémosla hoy».
- **S-03** Mantener presionado tiene una alternativa accesible para el lector de pantalla.
- **S-04** No se marcan días anteriores a la creación de la meta. `createdOn` es el `effectiveFrom` de la creación.
- **S-05** El límite de 6 días es de la interfaz. El servidor acepta fechas más antiguas, porque pueden llegar tarde por falta de internet, y rechaza fechas futuras según la zona horaria más adelantada (UTC+14).
- **S-06** En el regreso se sugiere la primera meta en rescate programada para hoy o, si no hay, la primera de hoy. «Ver todas» muestra el resto.
- **S-07** Un día sin marcar se muestra neutro en los 7 y los 30 días, sin rojo ni cruces.
- **S-30** Una «apertura» es cada vez que la app pasa a primer plano. El mensaje de regreso oculta los 7 días y el progreso hasta tocar «Ver todas» o marcar la meta.
- **S-08** Límites de texto: rutina y versión mínima 120, porqué y deseo 300 caracteres.

**Cuenta**

- **S-09** Registrarse e iniciar sesión necesitan internet. La guía de inicio aparece después y se omite si la cuenta ya tiene metas.
- **S-10** El registro envía la zona horaria. La contraseña admite hasta 128 caracteres.
- **S-11** Si tras una sesión rechazada entra otra cuenta, la app avisa y borra los datos de la anterior antes de seguir.
- **S-12** Borrar la cuenta necesita internet y contraseña, o confirmar con Google, y es inmediato.
- **S-39** El servidor comprueba el token de Google: firma, emisor, destinatario, vencimiento y correo verificado. La cuenta se reconoce por el identificador de Google, no por el correo, que puede cambiar. De Google solo se guardan ese identificador y el correo.
- **S-40** Sin identificador de cliente configurado, la app no muestra el botón y el servidor responde que Google no está disponible. Elegir «cancelar» en Google no es un error.
- **S-41** Para confirmar el borrado cuenta la última forma de entrar en ese teléfono.

**Sincronización**

- **S-13** Si dos teléfonos crean el registro de la misma meta y fecha con ids distintos, el servidor conserva el primero y la app adopta ese id.
- **S-14** Después de cada respuesta, la app actualiza la revisión de origen de las operaciones en cola. Sin esto, dos ediciones seguidas sin internet chocarían entre sí.
- **S-15** Un conflicto no se guarda como operación aplicada; el reintento usa un `operationId` nuevo.
- **S-16** Se agrega la tabla `purged_goals`: `purgedGoalIds` la necesita y no está en el modelo de datos original.
- **S-17** Un registro sobre una meta borrada se acepta, por si se recupera. Sobre una eliminada, se descarta sin molestar a la persona.
- **S-26** Al recuperar una meta, la pausa va desde el día del borrado (o el siguiente, si ese día se cumplió) hasta el día anterior a recuperarla, en la zona horaria de la persona. El servidor usa las fechas en que recibe las operaciones: si el borrado y la recuperación llegan juntos tras varios días sin internet, no habrá pausa.
- **S-27** Crear una meta con un id propio ya usado responde `CONFLICT` con la meta actual. Si el id es ajeno o de una meta eliminada, responde `VALIDATION` en `id`. Un `operationId` reutilizado para otro cambio responde `VALIDATION`.
- **S-28** Editar una meta que está en «Borradas» se acepta, por si se recupera. Cumplidos los 30 días responde `NOT_FOUND`, aunque la limpieza diaria todavía no haya pasado.
- **S-29** Un id o una fecha mal formados son un error de la petición (`BAD_REQUEST`), no un `UserError`: la app nunca los envía.
- **S-31** Si el servidor rechaza un cambio, por ejemplo por una fecha futura cuando el teléfono tiene mal el día, el cambio no se pierde: ni él ni los siguientes de esa meta se envían hasta que la persona elija «Reintentar» o «Descartar». Descartar muestra lo que hay guardado en la cuenta.
- **S-32** El indicador aparece si un cambio lleva más de 1 s sin enviarse. Un cambio nuevo se intenta enviar enseguida y reinicia las esperas.

**Avisos, fotos e IA**

- **S-18** No hay aviso en un día sin metas programadas.
- **S-19** El aviso de noche solo conoce lo que está en ese teléfono: si se cumplió todo en otro y este no se abrió, aparecerá.
- **S-33** Sin «Hora exacta», Android puede retrasar un aviso hasta una hora: es su margen para ahorrar batería. Ajustes lo explica.
- **S-34** Si cambia la zona horaria, los avisos ya programados conservan la hora anterior hasta que se abre la app; al abrirla se corrigen.
- **S-35** El servidor se alojará en un servidor propio (VPS). La dirección y los accesos no se escriben en este repositorio, que es público.
- **S-20** Una meta con foto nueva se sincroniza primero sin foto y se actualiza al terminar la subida.
- **S-21** El servidor convierte todas las fotos a JPEG.
- **S-36** Al borrar una cuenta, o al eliminar o cambiar la foto de una meta, la foto deja de verse enseguida y su archivo se borra en la limpieza diaria.
- **S-37** El servidor rechaza imágenes de más de 24 megapíxeles. La app las envía mucho más pequeñas (RF-07.2).
- **S-22** El servidor limita la consulta de IA a 18 s, incluido su reintento, para responder antes de los 20 s.
- **S-23** «Mejorar con IA» solo propone texto, rutina y versión mínima. No cambia días ni momento.
- **S-24** El día del límite de IA se cuenta en la zona horaria guardada de la persona.
- **S-42** Las 3 preguntas de la guía y el pedido de metas a la IA son la misma pantalla. También se abre con «Ayúdame a elegir», en Hoy sin metas y en el formulario de una meta nueva mientras el texto está vacío.
- **S-43** Al agregar una propuesta de la IA, la meta guarda también el porqué que escribió la persona. Las plantillas no lo llevan.
- **S-44** «Usar esta» cambia el texto de la meta. La rutina y la versión mínima solo se completan si estaban vacías.
- **S-45** La guía se abre sola una vez por cuenta y teléfono, cuando termina la primera descarga y no hay metas activas ni en «Borradas». Si la IA falla o no hay internet, la misma pantalla ofrece plantillas, reintentar y escribir a mano.

**Diseño**

- **S-25** Por contraste (medido con la paleta): no se escribe texto normal sobre las montañas claras cercanas (3,48:1) ni texto secundario sobre el cielo claro (4,07:1). En tema oscuro, los botones de acción llevan texto `#2A1230` (7,93:1), porque el blanco no alcanza (2,16:1).
- **S-38** Rediseño visual pedido por la persona el 2026-12-26. No cambia qué hace la app. Donde difiere de «Diseño y experiencia» del documento de origen, manda esto:
  - Fondo claro `#FFF9F4`. Tarjeta: `#FFFFFF` en claro y `#3A1C42` en oscuro. Tarjeta cumplida: `#FFE6EC` y `#54284F`, siempre junto con el ícono de cumplida.
  - Título 34 en Hoy, Bienvenida y el nombre de la meta; 24 en las demás pantallas.
  - Cada meta y cada grupo de opciones va en una tarjeta con esquinas de 20.
  - Bajo «Hoy» se ve la fecha del día elegido, también si es hoy.
  - Cada uno de los 7 días muestra su avance con un anillo; completo lleva además una marca. Un día sin cumplir se ve neutro (S-07).
  - Los 7 días del formulario caben en una fila en una pantalla de 360.
  - Los últimos 30 días se ordenan por día de la semana.

**Diseño con Sol (P-18)**

- **S-46** Sol y el paisaje se mueven hasta 30 s después de abrir la pantalla o de un cambio, y luego descansan para no gastar batería.
- **S-47** El cielo de Hoy tiene 6 colores fijos según el avance, para que el texto cumpla el contraste AA en todos. En el tema oscuro siempre es de noche y va aclarando.
- **S-48** Cada meta tiene un color según su orden de creación. El color nunca es la única señal: siempre hay un ícono o un texto.
- **S-49** «Mínimo» aparece en la meta solo si tiene una versión mínima escrita (S-02). Mantener presionado sigue funcionando.
- **S-50** La barra inferior llega con «Tu mes». Hasta entonces se mantiene el botón «+».
- **S-51** Donde este diseño difiere de S-38, manda este.
- **S-52** En «Tu mes», hoy sin marcar no cuenta en el total de una meta ni rompe su racha del mes. Un «día de sol» necesita al menos una meta programada.
- **S-53** Las metas en «Borradas» no aparecen en «Tu mes»; al recuperarlas vuelven con su historial. No se puede ir a un mes anterior al de la primera meta.
- **S-54** En la rueda se elige un día tocándola o arrastrando hacia los lados; hacia arriba y abajo se desliza la pantalla. Las flechas hacen lo mismo sin gestos finos.
- **S-55** Los nombres dentro de la rueda no crecen con la letra del teléfono: están completos en la lista de abajo.
- **S-56** En el formulario, el cielo y Sol muestran el momento elegido; de noche sale una luna dormida. Por eso el momento deja de estar en «Más detalles».
- **S-57** En el detalle, los últimos 30 días son un sendero que sube hacia Sol: punto lleno si se cumplió, con borde si fue la versión mínima, hueco si no se marcó y pequeño si no tocaba. Ningún día se señala como fallo (S-07).
- **S-58** La primera pregunta de la guía ofrece ejemplos que se tocan para no empezar en blanco. Lo escrito se puede cambiar igual.
- **S-59** «Agregar» y «Editar» se mantienen en cada idea, aunque el diseño muestre solo un «+»: RF-02.2 pide poder editarla. «Mejorar con IA» sigue siendo una hoja sobre el formulario, para no perder de vista lo escrito.
- **S-60** Un aviso apagado dice «Apagado» y su hora no se puede tocar: el color no es la única señal.
- **S-61** El icono se dibuja con el mismo código que Sol: una prueba compara los archivos de Android con ese dibujo. Si Sol cambia, el icono se actualiza con las demás imágenes de referencia.

### Decisiones ya propuestas en el origen

| Decisión | Valor | Antes de |
| --- | --- | --- |
| Paquete | `com.mismetas`. En Google Play no se puede cambiar después de publicar | Fase 0 |
| Teléfonos | Decidido: solo Android | Fase 0 |
| Recuperar contraseña | Antes de publicar; necesita servicio de correo | Fase 1 |
| Google o Apple | Google sí (P-15). Apple no | Fase 1 |
| Servidor | Desarrollo local hasta terminar la fase 4 | Fase 5 |
| Presupuesto de IA | 20 consultas por persona al día y tope mensual en la cuenta de la API | Fase 7 |
