# Tareas: versión 3

**Estado:** aprobadas el 2026-12-31. Los números siguen después de los de la versión 2.

**Reglas:** una parte a la vez y con aprobación · primero las pruebas (🧪), y comprobar que fallan · un commit por tarea, con su identificador · al terminar la parte: todas las pruebas, tareas marcadas, APK, resumen y espera de aprobación.

👤 marca lo que necesita a la persona.

## Parte 3.0: ordenar lo que ya existe (RF-25, RF-26)

- [x] **T170** Guardar las consultas y operaciones de la app 13, y probarlas en CI contra el servidor · RNF-14
  - 🧪 Falla si crece un tipo enumerado que esa app conoce. La prueba de la app 8 se conserva
- [x] **T171** Leer en `changes` solo las tablas con cambios
  - 🧪 Misma respuesta que antes en cuentas al azar; páginas cortadas a la mitad
  - Medir antes y después con el flujo «Rendimiento»
  - Medido tres veces cada versión: el percentil 95 de `changes` fue de 195 a 258 ms antes y de 195 a 318 ms después. La máquina varía más que el cambio, así que no se puede afirmar una mejora de tiempo. Lo que sí se comprueba es que no se leen las tablas sin cambios
- [x] **T172** Probar y crear la pausa en el dominio de la app y del servidor
  - 🧪 Con y sin fecha final, reanudar antes, borrar y recuperar en pausa, cambiar los días en pausa también desde la app 13 (S-119)
  - 🧪 Racha, rescate, porcentaje y retos no cambian durante la pausa
- [x] **T173** Crear las áreas en el servidor · V13
  - 🧪 Área ajena, quitar un área con metas, área de la app cambiada en dos teléfonos
  - 🧪 Ningún nombre de área en los registros (RNF-15); la imagen publicada arranca con la base nueva
- [x] **T174** Crear el esquema 9 de Drift y la sincronización · RNF-13
  - 🧪 Actualizar desde el esquema 8 con cambios sin enviar; una meta espera a su área
- [x] **T175** Ajustar los avisos a la pausa
  - 🧪 Todas en pausa, con y sin fecha: tampoco llega el aviso general
- [x] **T176** 👤 Mostrar el diseño; después crear «Mis metas», con buscador y filtros
  - 🧪 Tildes, mayúsculas, filtros combinados, sin resultados, 200 metas en menos de 100 ms (RNF-17), lector de pantalla
- [x] **T177** Crear áreas en Ajustes, el formulario y «Tu mes»; pausa en el detalle y para todas
  - 🧪 Contraste de los 12 colores en claro y oscuro; límite de 12
- [x] **T178** Crear las plantillas por área y el límite de metas elegible
  - 🧪 Sin internet; el límite sugiere y nunca impide guardar
- [x] **T179** Probar dos teléfonos, medir y publicar · 👤 autorizar
  - T138 y T161 siguen pendientes: la persona pidió publicar sin esperar la lista (P-38)
  - Hecho el 2026-12-31: dos teléfonos contra la imagen del servidor, con áreas, pausa y cortes de conexión. Pasan las 11 pruebas con tres semillas
  - Medido el 2026-12-31: `main` y la parte 3.0 alternadas en la misma máquina, en cuatro máquinas de GitHub. El percentil 95 cambió de media −9 % al bajar una página, −2 % al buscar cambios y −5 % al marcar: no hay retroceso. En ejecuciones sueltas, dos de tres pasaron de 300 ms por la máquina (P-31)
  - Publicada el 2026-12-31: servidor con la migración V13 y app 0.3.0 (14), por enlace directo. La ficha del portafolio sigue en la 13

**Revisión:** la persona encuentra una meta en segundos, pausa otra y su racha sigue igual al volver. Sin usar áreas, Hoy se ve como antes.

## Parte 3.1: otros ritmos (RF-27 a RF-29)

- [x] **T180** Probar y crear en la app la semana y la racha semanal
  - 🧪 Ejemplo de RF-27; semanas con descansos, pausa y creación a mitad; cambio de ritmo; historiales al azar contra una regla simple
  - 🧪 Las metas de días fijos dan lo mismo que antes
- [x] **T181** Crear veces por semana, «para dejar» y subida en el servidor · V14
  - 🧪 Días o cantidad cambiados desde la app 13; combinaciones no permitidas (RF-28.4)
- [x] **T182** Crear el esquema 10 de Drift y la sincronización
  - 🧪 Cambiar el ritmo en un teléfono y marcar en otro sin internet
- [x] **T183** Llevar el ritmo a avisos, «Tu mes», «día de sol» y datos para la IA
  - 🧪 El aviso de noche no cuenta las semanales (S-118); la IA no las ve como falladas (S-121); semana partida entre dos meses
- [x] **T184** Probar y crear la propuesta de subir
  - 🧪 7 días no seguidos, «Ahora no», bajar, llegar al final, valor que se pasaría del final
- [x] **T185** 👤 Mostrar el diseño; después llevar los tres ritmos al formulario, a Hoy y al detalle
  - 🧪 «1 de 3 esta semana», grupo de completas, texto sobre sustancias siempre visible, lector de pantalla
- [x] **T186** Probar dos teléfonos, medir y publicar · 👤 autorizar
  - Hecho el 2027-01-01: dos teléfonos contra la imagen del servidor, con los tres ritmos y cortes de conexión. Pasan las 12 pruebas con tres semillas
  - Medido el 2027-01-01 en GitHub, tres veces cada una: la parte 3.1 cumple RNF-02 en dos y `main` en una. Alternadas en la misma máquina, el percentil 95 no empeora: no hay retroceso. Las demás pasaron de 300 ms por la máquina (P-31)
  - Publicada el 2027-01-01: servidor con la migración V14 y app 0.3.1 (15), por enlace directo. La ficha del portafolio sigue en la 13

**Revisión:** la persona crea una meta de 3 veces por semana y nunca la ve como atrasada.

## Parte 3.2: planes (RF-30, RF-31)

- [x] **T190** Probar y crear metas grandes, pasos, tareas y fechas en el dominio de la app
  - 🧪 Tarea que pasa de día, 29 de febrero, paso siguiente, terminar y volver a abrir
- [x] **T191** Crear el módulo `planner` en el servidor · V15
  - 🧪 Recurso ajeno, paso de una meta grande quitada, más de 3 elegidas, textos vacíos al quitar, registros limpios (RNF-15)
- [x] **T192** Quitar las tareas hechas hace 30 días en la limpieza diaria
- [x] **T193** Crear el esquema 11 de Drift y la sincronización
  - 🧪 Un paso espera a su meta grande; los dos teléfonos reordenan pasos
- [x] **T194** Agregar las fechas especiales al aviso de mañana
  - 🧪 Día sin metas, aviso apagado, nombre oculto en la pantalla bloqueada (RF-06.8, S-117)
- [x] **T195** 👤 Mostrar el diseño; después crear metas grandes y sus pasos
- [x] **T196** Crear tareas, fechas y «Preparar mañana», y mostrarlos en Hoy
  - 🧪 Orden: rescate, elegidas, importantes; orden de la IA (S-116); imágenes de la versión 2 sin cambios (RNF-16)
- [x] **T197** Actualizar la política de privacidad, probar dos teléfonos, medir y publicar · 👤 autorizar
  - Hecho el 2027-01-01: la política de privacidad menciona los planes, y se publicó antes que la app
  - Dos teléfonos contra la imagen del servidor, con lo planeado y cortes de conexión. Pasan las 13 pruebas con tres semillas
  - Medido el 2027-01-01 en GitHub, tres veces cada una: la parte 3.2 y `main` cumplen RNF-02 en una cada una, con cifras parecidas. No hay retroceso; las demás pasaron de 300 ms por la máquina (P-31)
  - Publicada el 2027-01-01: servidor con la migración V15 y app 0.3.2 (16), por enlace directo. La ficha del portafolio sigue en la 13

**Revisión:** la persona prepara mañana en un minuto y, al día siguiente, marcar sigue tomando 10 segundos.

## Parte 3.3: reflexión (RF-32, RF-33)

- [x] **T200** Probar y crear en la app mejor hora, comparación y revisión del mes
  - 🧪 Menos de 10 días con hora, empate, mes en curso hasta el mismo día, primer mes sin anterior
- [x] **T201** Crear motivo y hora en `goal`, y el módulo `journal` con notas y revisiones · V16
  - 🧪 Conflicto de notas, desmarcar borra la hora, motivo sin «Hoy no puedo», registros limpios
  - 🧪 Nada de esto sale hacia la IA (P-37)
- [x] **T202** Crear el esquema 12 de Drift y la sincronización
  - 🧪 Dos notas del mismo día sin internet: no se pierde ninguna (S-110)
- [x] **T203** 👤 Mostrar el diseño y los cinco ánimos; después crear nota, ánimo y motivos
  - 🧪 Cerrar sin elegir, nunca se pide por un día sin cumplir (RF-32.5), solo lectura después de 6 días
- [x] **T204** Crear mejor hora, comparación y revisión en el detalle y «Tu mes»
  - 🧪 Menos que el mes anterior: sin rojo, flechas ni comentarios; una sola oferta en Hoy
- [x] **T205** Actualizar la política de privacidad, probar dos teléfonos, medir y publicar · 👤 autorizar
  - Hecho el 2027-01-01: la política de privacidad menciona notas, ánimos, motivos, la hora y las revisiones, y se publicó antes que la app
  - Dos teléfonos contra la imagen del servidor, con cortes de conexión. Pasan las 14 pruebas con tres semillas
  - Medido el 2027-01-01 en GitHub, tres veces cada una: la parte 3.3 cumple RNF-02 en dos y `main` en tres. La que no, 315 ms, tocó la máquina más lenta; las otras dos dan cifras como las de `main` (P-31)
  - Publicada el 2027-01-01: servidor con la migración V16 y app 0.3.3 (17), por enlace directo. La ficha del portafolio sigue en la 13

**Revisión:** la persona anota su día en menos de 10 segundos y nada le recuerda lo que no hizo.

## Parte 3.4: recuerdos (RF-34)

- [x] **T210** Probar y crear cartas, «Lo logré» y resumen del año en el dominio de la app
  - 🧪 Límites de 7 días y 5 años, año con pocos datos, cambio de año
- [x] **T211** Agregar cartas y «Lo logré» a `journal` · V17
  - 🧪 Abrir antes de tiempo, abrir en dos teléfonos, texto vacío al quitar, registros limpios
- [x] **T212** Crear el esquema 13 de Drift y la sincronización
- [ ] **T213** 👤 Mostrar el diseño; después crear «Recuerdos» y el resumen del año
  - 🧪 El lector de pantalla tampoco lee una carta cerrada; orden de las ofertas en Hoy
- [ ] **T214** Actualizar la política de privacidad, probar dos teléfonos, medir y publicar · 👤 autorizar

**Revisión:** la persona escribe una carta y no puede leerla antes de su fecha.

## Cierre

- [ ] **T220** Recorrer los criterios RF-25 a RF-34 y anotar en `verificacion.md` la prueba de cada uno
- [ ] **T221** Comprobar RNF-01 a RNF-17 y la lista del teléfono · 👤
- [ ] **T222** Actualizar `CLAUDE.md`, la guía y la restauración de copias con las tablas nuevas
