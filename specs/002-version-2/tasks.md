# Tareas: versión 2

**Estado:** aprobadas el 2026-12-27. Los números siguen después de los de la versión 1.

**Reglas:** una parte a la vez y con aprobación · primero las pruebas (🧪), y comprobar que fallan · un commit por tarea, con su identificador · al terminar la parte: todas las pruebas, tareas marcadas, APK, resumen y espera de aprobación.

👤 marca lo que necesita a la persona.

## Parte 2.0: recuperar la contraseña (RF-24)

- [x] **T100** Comprobar el servicio de correo · P-28
  - Hecho el 2026-12-27: buzón propio que solo envía, con su clave creada y guardada en el servidor. El dominio ya tenía SPF, DKIM y DMARC, y Gmail aceptó el correo de prueba
  - La persona confirmó que el correo de prueba llegó bien
- [x] **T101** Probar y crear el código de recuperación en el dominio
  - 🧪 6 cifras, 15 minutos, un solo uso, quinto intento, código nuevo que anula el anterior
- [x] **T102** Crear `MailPort` con adaptadores `off` y `smtp`
  - 🧪 Ni el correo ni el código aparecen en los registros del sistema (RNF-12)
- [x] **T103** Crear las rutas y su límite de intentos
  - 🧪 Misma respuesta exista o no la cuenta; cuenta solo de Google; cierre de todas las sesiones; dos intentos a la vez
- [x] **T104** 👤 Mostrar el diseño; después crear las pantallas y `RecoverCubit`
  - 🧪 Mismo mensaje para todo código inválido; los cambios pendientes se conservan (RF-24.7)
- [x] **T105** Actualizar la política de privacidad y la guía, y publicar
  - Copia de la base, servidor, comprobación con la app 8 y APK · 👤 autorizado
  - Publicado el 2026-12-27: servidor, política y APK 9 (0.2.0). La recuperación se probó en el servidor real con una cuenta temporal, ya borrada

**Revisión:** la persona recupera una contraseña de verdad y el correo no llega a «no deseados».

## Parte 2.1: días difíciles y progreso (RF-16, RF-17)

- [x] **T110** Guardar las consultas y operaciones de la app 8, y probarlas en CI contra el servidor · RNF-10
  - 🧪 Falla si se agrega un valor a un tipo enumerado que esa app conoce
- [x] **T111** Probar y cambiar la regla «le toca» en la app: racha, rescate, mejor racha y porcentaje
  - 🧪 Ejemplo de RF-16; sin descansos ni reinicios, igual que la regla anterior en historiales al azar
  - 🧪 10 metas con 3 años de registros
- [x] **T112** Crear descansos, `skipped` y reinicio en el servidor · V10
  - 🧪 Fechas permitidas, operación repetida, recurso ajeno, páginas de `changes`
  - 🧪 La imagen publicada arranca con la base nueva
- [x] **T113** Crear el esquema 5 de Drift y la sincronización de lo nuevo · RNF-09
  - 🧪 Actualizar desde el esquema 4 con cambios pendientes; descarga completa después; cola con operaciones sin meta
- [x] **T114** Ajustar los avisos
  - 🧪 Sin avisos en un descanso, también si se toma para mañana; «hoy no puedo» no cuenta como pendiente (RF-16.4)
- [x] **T115** 👤 Mostrar el diseño; después crear descanso, «hoy no puedo» y «empezar de nuevo» en Hoy y en el detalle
  - 🧪 6 días anteriores, deshacer, lector de pantalla, imágenes de referencia
- [x] **T116** Crear mejor racha, porcentaje e historial por meses
  - 🧪 «18 de 22» junto al porcentaje; descansos en la rueda; «día de sol» según el cambio de RF-14
- [x] **T117** Probar dos teléfonos, medir y publicar · 👤 autorizar
  - Medida del 2026-12-27 con el flujo «Rendimiento» (RNF-02, percentil 95 más lento de cada ejecución). `main`: 191, 218 y 440 ms. Esta parte: 242, 294, 461 y 474 ms. El resultado depende de la máquina que asigna GitHub, y las dos versiones pasan de 300 ms en las lentas. Esta parte es algo más lenta en las rápidas, porque `changes` hace una consulta más. Revisar en T126, antes de añadir otra consulta.

**Revisión:** la persona actualiza desde la app anterior, conserva todo y un descanso no rompe su racha.

## Parte 2.2: planta, logros, premios y retos (RF-18, RF-19)

- [x] **T120** Probar y crear en la app los cálculos de planta, logros y retos
  - 🧪 Días no seguidos, día corregido, metas en «Borradas» y logros previos (S-64)
- [x] **T121** Crear el módulo `progress` en el servidor · V11
  - 🧪 Un solo reto activo, reto terminado que no cambia, un premio por logro, recurso ajeno
- [x] **T122** Sumar los días de una meta al eliminarla
  - 🧪 La planta no se encoge; eliminación y suma ocurren juntas o ninguna (S-65)
- [x] **T123** Crear el esquema 6 de Drift y la sincronización
  - 🧪 Dos teléfonos empiezan un reto sin internet (S-77); eliminar una meta limpia todo lo suyo
- [x] **T124** 👤 Mostrar el diseño de la planta y las celebraciones; después dibujarlas
  - 🧪 Todas las etapas en claro, oscuro y sin movimiento; nunca triste (RF-18.2)
- [x] **T125** Crear «Tu planta», premios y retos
  - 🧪 Una sola celebración por logro, dejar un reto, texto al 200 % y lector de pantalla
- [x] **T126** Probar dos teléfonos, medir y publicar · 👤 autorizar
  - Hecho el 2026-12-27: dos teléfonos contra el servidor real, con premios y retos. Medida con el flujo «Rendimiento» (RNF-02, percentil 95 más lento de cada ejecución): `main`, 340, 471 y 523 ms; esta parte, 238, 296, 349 y 365 ms. No es más lenta que la publicada, pero en las máquinas lentas de GitHub sigue pasando de 300 ms. Publicada como versión 11 el 2026-12-27.

**Revisión:** la persona ve crecer la planta y un día sin cumplir no le quita nada.

## Parte 2.3: cantidades, temporizador e inicio del día (RF-20 a RF-22)

- [x] **T130** Probar y crear cantidad, duración e importante en el dominio de la app y del servidor · V12
  - 🧪 Límites, cantidad o duración pero no ambas, cambio de cantidad sin tocar días anteriores
- [x] **T131** Crear `addAmount` y lo que hace la app 8 con metas con cantidad
  - 🧪 Suma repetida, negativa y simultánea; `DONE` y `NONE` de la app 8
- [x] **T132** Crear el esquema 7 de Drift y sumar los cambios pendientes a lo recibido
  - 🧪 3 en un teléfono y 2 en otro son 5, con cortes al azar
- [x] **T133** 👤 Mostrar el diseño; después llevar cantidades, importantes y frase a Hoy y al formulario
  - 🧪 Rescate antes que importantes; como máximo 3; sumar, restar y completar con lector de pantalla
- [x] **T134** Probar y crear el temporizador sin pantallas
  - 🧪 Pausa, cierre de la app, reinicio del teléfono, medianoche y uno a la vez
- [x] **T135** Crear el aviso final y la cuenta atrás de Android
  - 🧪 Pausar y terminar cancelan el aviso; sin «Hora exacta» se explica (S-80)
- [x] **T136** 👤 Mostrar el diseño; después crear el modo enfoque y «¿Cómo lo contamos?»
- [x] **T137** Elegir el paquete de audio, generar los sonidos y agregarlos · P-30
  - Sin un paquete compatible con Flutter 3.50.4: proponer alternativa y esperar respuesta
- [ ] **T138** Probar dos teléfonos, medir RNF-11 en el teléfono y publicar · 👤 autorizar
  - Hecho el 2026-12-27: dos teléfonos contra el servidor real, con cantidades y cortes de conexión; temporizador, sonido, pantalla encendida y app cerrada en un emulador. Publicada como versión 12. Falta medir RNF-11 en un teléfono real: 60 minutos con la pantalla apagada.

**Revisión:** marcar una meta simple sigue siendo un solo toque.

## Parte 2.4: IA que acompaña (RF-23)

- [x] **T150** Crear `CompanionPort`, `CompanionContext` y el adaptador falso · P-25, P-29
  - 🧪 El cuerpo enviado no contiene correo, foto, porqué ni ids
- [x] **T151** Crear chat, resumen y orden en el servidor
  - 🧪 Límite compartido y devolución si falla, meta ajena o inventada, historial demasiado largo, mensaje de peligro
- [x] **T152** Conectar Groq
  - 🧪 Respuesta inválida, tiempo agotado e instrucciones escondidas en el texto de una meta
- [x] **T153** Crear el esquema 8 de Drift, la aceptación y las alternativas sin IA
  - 🧪 Cerrar sesión borra la conversación; resumen y orden sin internet (RF-23.8)
- [x] **T154** 👤 Mostrar el diseño; después crear «Conversar», resumen y orden del día
  - 🧪 Nada se guarda sin aceptar; el orden termina a medianoche
- [x] **T155** Actualizar la política de privacidad y comprobar con el modelo real · 👤 clave de Groq en el servidor
- [x] **T156** Medir y publicar · 👤 autorizar
  - Hecho el 2026-12-29. Publicada como versión 13. En un emulador: actualizar desde la 12 con un cambio sin enviar, conversar, aceptar y rechazar, resumen, orden del día, sin internet y cerrar sesión.
  - Medida con 50 personas en GitHub, que reparte máquinas de distinta velocidad. Percentil 95 al buscar cambios, marcar y bajar una página: la 2.4, 222, 255 y 292 ms en una rápida, y 311, 346 y 410 ms y 311, 340 y 457 ms en dos lentas. La 2.3, en las mismas horas: 222, 249 y 276 ms, y 203, 243 y 223 ms en rápidas, y 316, 352 y 502 ms en una lenta. No hay retroceso; RNF-02 se cumple solo en las rápidas, y se revisa en T161.

**Revisión:** la persona conversa, acepta una propuesta y rechaza otra; solo se guarda la aceptada.

## Cierre

- [x] **T160** Recorrer los criterios RF-16 a RF-24 y anotar en `verificacion.md` la prueba de cada uno
- [ ] **T161** Comprobar RNF-01 a RNF-12 y la lista del teléfono · 👤
  - 2026-12-30: comprobado todo lo que no necesita un teléfono. Faltan la lista de `verificacion.md`, con la medida de RNF-11 (también cierra T138). RNF-02, aceptado por la persona el 2026-12-31 (P-31).
  - 2027-01-01: la persona probó la app 0.3.0 en su teléfono (abrir Hoy, temporizador con la pantalla bloqueada y TalkBack, entre otras cosas) y respondió «todo bien». No dio la medida de 60 minutos de RNF-11 ni recorrió la lista completa
- [x] **T162** Actualizar `CLAUDE.md`, la guía y la restauración de copias con las tablas nuevas
