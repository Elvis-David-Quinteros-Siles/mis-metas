# Tareas: versión 1

**Estado:** Fases 0 a 3 terminadas el 2026-12-25 y Fases 4 a 6 el 2026-12-26. Los identificadores son los del documento de origen; ➕ marca las tareas agregadas.

**Reglas:** una fase a la vez · primero las pruebas (🧪), y comprobar que fallan · un commit por tarea, con su identificador · al terminar la fase: todas las pruebas, tareas marcadas, resumen y espera de aprobación.

`P-xx` indica una decisión aprobada de `spec.md` que afecta a la tarea.

## Fase 0: base del proyecto

- [x] **T001** Confirmar y fijar versiones compatibles de Flutter, Spring Boot, Java y paquetes · P-01
  - Resolver los puntos «por comprobar» de `plan.md` y anotar allí las versiones exactas
  - Si algo no es compatible: proponer alternativa y esperar respuesta
- [x] **T002** Crear repositorio, `docker-compose.yml`, `.gitignore` y `.env.example`; completar `CLAUDE.md` · P-02
- [x] **T003** Crear el backend con Flyway, estado de salud y pruebas de ArchUnit
  - 🧪 Salud responde sin detalles; ArchUnit falla ante una violación de ejemplo
- [x] **T004** Crear la app solo para Android, con tema, rutas, idioma e inyección de dependencias
  - 🧪 La app abre; el dominio no importa Flutter, Drift ni GraphQL
- [x] **T005** Configurar CI: formato, análisis, pruebas, cobertura del dominio (RNF-04) y compilación (RNF-06) · P-02
- [x] **T006** ➕ Configurar CD: imagen del servidor en Docker Hub y APK en GitHub (RNF-08) · P-14
  - 🧪 La imagen arranca y responde en `/actuator/health`; si la CI falla, no se publica nada

**Revisión:** un solo comando levanta los servicios, y la app abre una pantalla vacía.

## Fase 1: cuentas y seguridad (RF-01)

- [x] **T010** Probar y crear el dominio de usuario y sesión · P-03
  - 🧪 Correo, contraseña de 10 a 128, rotación, vencimiento, repetición antes y después de 30 s (RF-01.7)
- [x] **T011** Crear registro, inicio, renovación y cierre de sesión · P-04, P-05
  - 🧪 Mismo mensaje para correo o contraseña incorrectos (RF-01.2); cierre con token de renovación, también repetido
- [x] **T012** Configurar Spring Security, JWT, rutas y límite de intentos
  - 🧪 Sin token, vencido, firma falsa, reutilizado, ruta desconocida y exceso de intentos
  - 🧪 Los registros del sistema no contienen datos privados (RNF-05)
- [x] **T013** Crear pantallas de acceso, `AuthBloc` y guardado seguro de tokens
  - 🧪 Varias peticiones con token vencido hacen una sola renovación (RF-01.3); cierre sin internet y revocación al reconectar (RF-01.5)
- [x] **T014** Crear borrado de cuenta en el servidor y en Ajustes
  - Incluye la base de `/graphql` con `me`, `updateTimeZone` y `deleteAccount`: el borrado es una mutación y el resto del esquema llega en T022
  - 🧪 Contraseña incorrecta; después de borrar, el token anterior ya no sirve

**Revisión:** pasan las pruebas de token vencido, reutilizado y ausente.

## Fase 2: metas en el servidor (RF-03, RF-05, RF-08)

- [x] **T020** Probar y crear `Goal`, `Schedule` y `CheckIn`. `StreakCalculator` pasa a T030 · P-06, P-08
  - 🧪 Límites de texto, al menos un día, horarios por fecha, fechas futuras y pausa al recuperar (RF-05.6, S-26)
- [x] **T021** Crear casos de uso, puertos y persistencia
  - 🧪 Integración con PostgreSQL real; todo filtra por `userId`
- [x] **T022** Crear el esquema GraphQL y sus controladores
  - 🧪 Campo ausente frente a `null`; profundidad y complejidad; recurso ajeno igual a inexistente
- [x] **T023** Crear operaciones idempotentes, revisiones y `changes` · P-07
  - 🧪 Operación repetida, dos escrituras a la vez, páginas de `changes`, conflicto y registro duplicado (S-13)
- [x] **T024** Crear la limpieza de metas borradas después de 30 días
  - 🧪 Día 29 frente a día 30; `purgedGoalIds`; no quedan textos

**Revisión:** una persona no puede leer ni cambiar los datos de otra.

## Fase 3: uso diario en el teléfono (RF-03, RF-04, RF-05, RF-08, RF-11, RF-13)

- [x] **T030** Crear tablas de Drift, casos de uso y cola de operaciones
  - 🧪 Racha con el ejemplo de RF-05, cambio de días, versión mínima y pausa en «Borradas»; rescate · P-06
  - 🧪 El cambio y su operación se guardan juntos o no se guardan
- [x] **T031** Crear la pantalla Hoy con amanecer, 7 días y grupos · P-09
  - 🧪 Marcar y desmarcar, 6 días anteriores, días futuros y paso de medianoche
- [x] **T032** Crear formulario, detalle, borrar, deshacer y recuperar · P-08
  - 🧪 Validaciones, sugerencia desde 6 metas y «Deshacer» de 8 segundos
  - Foto y «Mejorar con IA» no aparecen hasta las fases 6 y 7
- [x] **T033** Agregar versión mínima, rescate y mensaje de regreso · P-10
  - 🧪 2 días frente a 3 días desde la última apertura; nunca hay lista de días fallados
- [x] **T034** Comprobar accesibilidad, tema y estados vacíos
  - Selector de tema en Ajustes (RF-13)
  - 🧪 Imágenes de referencia en claro, oscuro y texto al 200 %; contraste (S-25)
  - Completar el aviso de cambios pendientes al cerrar sesión (RF-01.5), que necesita la cola de T030

**Revisión:** todo funciona en modo avión.

## Fase 4: sincronización (RF-12)

- [x] **T040** Enviar operaciones pendientes con reintentos
  - 🧪 Orden, esperas de 2, 8, 30 y 120 s, respuesta perdida sin duplicados y revisión de origen (S-14)
- [x] **T041** Recibir cambios y resolver conflictos
  - 🧪 Edición de campos distintos y del mismo campo; metas eliminadas; varias páginas
- [x] **T042** Probar dos teléfonos con la misma cuenta y cortes de conexión
  - Incluye el indicador de cambios pendientes (RF-12.3) y el envío de la zona horaria

**Revisión:** no hay duplicados ni cambios perdidos en la prueba con dos teléfonos.

## Fase 5: avisos (RF-06)

- [x] **T050** Programar avisos de mañana y noche · P-11
  - 🧪 Días sin metas, todo cumplido, desmarcar después de cumplir horizonte de 14 días y aviso general desde el día 15 (RF-06.9)
- [x] **T051** Crear ajustes de hora, permiso, «Hora exacta» y privacidad. Los horarios van al servidor; lo demás queda en el teléfono · P-09, P-12
  - 🧪 Permiso rechazado; un horario cambiado llega al otro teléfono
- [x] **T052** Probar reinicio, cambio de zona horaria y metas completas

**Revisión:** los avisos llegan en un teléfono Android real, también con ahorro de batería. Comprobado en un emulador con Android 16 y en el teléfono de la persona, sin una prueba específica con ahorro de batería.

## Fase 6: fotos (RF-07)

- [x] **T060** Crear `FileStoragePort` y los adaptadores de disco y S3
  - 🧪 Las mismas pruebas para ambos adaptadores
- [x] **T061** Crear rutas de subida y lectura protegidas · P-09
  - 🧪 Archivo falso, mayor de 5 MB, foto ajena y metadatos eliminados
  - Incluye la limpieza de fotos sin meta y el borrado de archivos al eliminar una meta o una cuenta (RF-01.6, RF-08.3)
- [x] **T062** Elegir, reducir, mostrar y sincronizar fotos en la app
  - 🧪 Foto sin internet, subida interrumpida y foto vista en el otro teléfono

- [x] ➕ **T063** Mejorar el diseño de todas las pantallas · S-38 (RNF-03)
  - 🧪 Los 7 días en una fila, fecha siempre visible, avance de cada día e imágenes de referencia en claro, oscuro y texto al 200 %

**Revisión:** se rechazan un archivo falso, uno grande y una foto ajena.

## Ampliación: entrar con Google (RF-01.8 a RF-01.10) · P-15

- [x] ➕ **T064** Entrar, unir y borrar la cuenta con Google en el servidor · S-39
  - 🧪 Token con otra firma, otro destinatario, vencido o sin correo verificado; cuenta que ya existe, contraseña incorrecta y dos entradas a la vez
- [x] ➕ **T065** Botón «Continuar con Google» en la app · S-40, S-41
  - 🧪 Cancelar, sin internet, unir con contraseña y borrar confirmando con Google
- [x] ➕ **T066** Firmar el APK con una clave propia, fuera del repositorio
  - 🧪 Firma del APK y compilación sin la clave

**Revisión:** en un teléfono con cuenta de Google se entra, se cierra sesión y se vuelve a entrar con las mismas metas.

## Fase 7: IA y guía de inicio (RF-02, RF-09, RF-10)

- [x] **T070** Crear `GoalCoachPort`, adaptador falso y adaptador de Claude
  - 🧪 Respuesta inválida con un reintento, tiempo agotado y nada privado en el envío
- [x] **T071** Crear límite diario, validación y casos de seguridad · P-13
  - 🧪 Consultas simultáneas en el límite, falla sin descuento, deseo peligroso con `supportMessage` e instrucciones dentro del texto
- [x] **T072** Crear propuestas y «Mejorar con IA» en la app
  - 🧪 Nada se guarda sin «Agregar»; reintentar o escribir a mano
- [x] **T073** Crear la guía de inicio con plantillas de respaldo
  - 🧪 Saltar en cada paso, sin internet y cuenta que ya tiene metas
- [x] **T074** Cambiar el adaptador de Claude por el de Groq · P-16
  - 🧪 Las mismas pruebas de T070, con el formato de Groq

**Revisión:** la app sigue siendo útil con la IA apagada.

## Fase 9: diseño con Sol (RF-14, RF-15) · P-17, P-18

Va antes de la Fase 8.

**Primera parte: acceso y Hoy**

- [x] ➕ **T090** Crear a Sol y su paisaje animado · S-46, S-47
  - 🧪 Cada ánimo, el descanso, el movimiento reducido y el contraste en los 6 cielos
- [x] ➕ **T091** Rehacer bienvenida, iniciar sesión y crear cuenta
  - 🧪 Mirada, ojos tapados, espiar, error sin tristeza y caracteres que faltan
- [x] ➕ **T092** Rehacer la pantalla Hoy · S-48, S-49
  - 🧪 Ánimo y frase según el avance, «Mínimo», sin metas e imágenes de referencia

**Segunda parte: Tu mes**

- [x] ➕ **T093** Calcular el mes en el dominio y mostrar «Tu mes» con la barra inferior · S-50
  - 🧪 Meses de 28 a 31 días, cambio de días, borradas, versión mínima y más de 8 metas

**Tercera parte: las demás pantallas**

- [x] ➕ **T094** Llevar el diseño a la guía, ideas, metas, avisos, Ajustes y «Borradas»
  - 🧪 Imágenes de referencia en claro, oscuro y texto al 200 %

**Añadido a pedido de la persona**

- [x] ➕ **T095** Crear el icono de la app con Sol · RF-15.7, S-61
  - 🧪 Los archivos de Android coinciden con el dibujo de Sol

**Revisión:** la persona prueba cada parte en su teléfono antes de seguir con la siguiente.

## Fase 8: cierre

- [x] **T080** Medir los requisitos no funcionales y corregir fallas
  - Resultados en `verificacion.md`; la persona comprobó la lista del teléfono con el APK 8
- [x] **T081** Recorrer todos los criterios `RF` y anotar la prueba que cubre cada uno
- [x] **T082** Escribir la guía para ejecutar, desplegar y restaurar una copia de la base

**Revisión:** cada criterio de aceptación tiene una prueba o una comprobación manual registrada.
