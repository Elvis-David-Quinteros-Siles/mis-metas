# Verificación de la versión 3

Fecha: 2027-01-01. Resume cómo se comprobó cada requisito de `spec.md`, con la versión 18 de la app (0.3.4) publicada.

El nombre de cada prueba lleva el número de su criterio. Para ver las de RF-34.2, por ejemplo, busca `rf34.2` en `app/` y `rf34_2` en `backend/`. Lo anterior está en `specs/001-version-1/verificacion.md` y `specs/002-version-2/verificacion.md`.

## Requisitos no funcionales

| Requisito | Resultado | Cómo se comprobó |
| --- | --- | --- |
| RNF-01 Hoy abre en menos de 2 s | **Falta en un teléfono** | Una prueba calcula 10 metas con 3 años de registros en menos de 250 ms |
| RNF-02 Consultas en menos de 300 ms | Aceptado (P-31) | Cumple en máquinas rápidas, no en lentas. Ver «Medida del servidor» |
| RNF-03 Accesibilidad | Cumple; **falta TalkBack en lo nuevo** | Pruebas `rnf03` de contraste, tamaño táctil y etiquetas; imágenes de cada pantalla con texto al 200 % |
| RNF-04 Dominio con 90 % de cobertura | Cumple | La CI falla por debajo de 90 %. En la app es 96,6 % |
| RNF-05 Registros sin datos privados | Cumple | Pruebas `rnf05`. En el servidor real, ninguna línea con correos ni tokens (2027-01-01, pocas horas después de actualizarlo) |
| RNF-06 Android 8 o superior | Cumple | `minSdk = 26`, compilado en la CI |
| RNF-07 Textos en archivos de idioma | Cumple | Búsqueda de textos fijos en los widgets: ninguno |
| RNF-08 Entrega continua | Cumple | Cada cambio en `main` publica la imagen y el APK |
| RNF-09 Actualizar no pierde nada | Cumple | `core_upgrade_test.dart`, con una base de la app 9 |
| RNF-10 La app 8 sigue funcionando | Cumple | `CompatibilidadApp8Test.java` |
| RNF-11 Temporizador, menos de 2 s en 60 min | **Falta en un teléfono** | Sin cambios desde la versión 2 |
| RNF-12 Registros sin chat, premios, resúmenes ni códigos | Cumple | Pruebas `rnf12` |
| RNF-13 Instalar la 3 encima de la 2 no pierde nada | Cumple | `core_upgrade_test.dart`: de la app 13, con cambios sin enviar, y de la 17 |
| RNF-14 La app 13 sigue funcionando | Cumple | `CompatibilidadApp13Test.java` ejecuta todas sus operaciones |
| RNF-15 Registros sin nada de lo nuevo | Cumple | Pruebas `rnf15`; las pruebas con dos teléfonos buscan además los textos en los registros del servidor |
| RNF-16 Hoy igual que en la versión 2 | Cumple; **falta la medida en un teléfono** | Comparadas punto por punto 14 imágenes de Hoy con las de la versión 2: solo cambia el ícono de «Mis metas», aprobado en S-124. La rapidez depende de RNF-01 |
| RNF-17 Buscar entre 200 metas en menos de 100 ms | Cumple | `goal_filter_test.dart` |

P-37, la IA no recibe nada de lo nuevo: una regla en `architecture_test.dart` y otra en `ReglasDeCapas.java` impiden que la IA use lo planeado o lo anotado.

### Medida del servidor

Flujo «Rendimiento» de GitHub Actions, como en las versiones anteriores. Percentil 95 de cada ejecución, el 2027-01-01:

| Servidor | Buscar cambios | Marcar una meta | Bajar una página |
| --- | --- | --- | --- |
| Parte 3.4 | 216 ms | 250 ms | 277 ms |
| Parte 3.4 | 314 ms | 355 ms | 445 ms |
| Parte 3.4 | 334 ms | 372 ms | 497 ms |
| Parte 3.3 | 196 ms | 215 ms | 228 ms |
| Parte 3.3 | 227 ms | 260 ms | 292 ms |
| Parte 3.3 | 284 ms | 308 ms | 330 ms |

GitHub reparte máquinas de distinta velocidad, y estas seis no permiten comparar. Por eso se midieron las dos imágenes por turnos en la misma máquina, seis veces cada una en dos máquinas:

| Servidor | Buscar cambios | Marcar una meta | Bajar una página |
| --- | --- | --- | --- |
| Parte 3.4 | 185 a 217 ms | 207 a 255 ms | 212 a 258 ms |
| Parte 3.3 | 181 a 206 ms | 198 a 242 ms | 204 a 259 ms |

La diferencia es menor que la que hay entre dos medidas iguales: no se ve un retroceso. En máquinas lentas sigue sin cumplirse, lo que la persona aceptó en P-31.

## Copias

El 2027-01-01 se restauró la copia real de ese día con `respaldo.sh --prueba`, que ahora cuenta también las diez tablas de la versión 3. En el servidor aún estaban vacías, así que se probó aparte, con una base temporal y una fila inventada en cada una: tras restaurarla, las diez volvieron idénticas.

## Criterios de aceptación

Los 61 criterios tienen al menos una prueba automática. «Dos teléfonos» son dos copias de la app contra un servidor en marcha, en `app/test_servidor/`; pasaron con tres semillas.

| Criterio | Pruebas | Dónde | Comprobación manual |
| --- | --- | --- | --- |
| RF-25.1 | 3 | `areas_page_test.dart`, `areas_sync_test.dart`, `AreaApiTest.java` | — |
| RF-25.2 | 12 | `areas_page_test.dart`, `areas_sync_test.dart`, `goal_filter_test.dart`, `AreaApiTest.java` | — |
| RF-25.3 | 3 | `dos_telefonos_test.dart`, `goal_list_page_test.dart`, `theme_test.dart` | — |
| RF-25.4 | 6 | `goal_filter_test.dart`, `goal_list_page_test.dart` | — |
| RF-25.5 | 3 | `goal_filter_test.dart`, `goal_list_page_test.dart` | — |
| RF-25.6 | 4 | `month_area_test.dart` | — |
| RF-26.1 | 13 | `hard_days_sync_test.dart`, `pause_page_test.dart`, `pause_test.dart`, `weekly_test.dart`, `GoalTest.java` | — |
| RF-26.2 | 3 | `pause_page_test.dart`, `pause_test.dart` | — |
| RF-26.3 | 7 | `pause_test.dart`, `reminder_plan_test.dart`, `weekly_test.dart`, `GoalTest.java` | — |
| RF-26.4 | 1 | `pause_test.dart` | — |
| RF-26.5 | 2 | `templates_test.dart` | — |
| RF-26.6 | 1 | `templates_test.dart` | — |
| RF-27.1 | 7 | `rhythm_pages_test.dart`, `rhythm_sync_test.dart`, `weekly_test.dart`, `RhythmApiTest.java`, `RhythmTest.java` | — |
| RF-27.2 | 4 | `rhythm_days_test.dart`, `rhythm_pages_test.dart`, `weekly_test.dart` | — |
| RF-27.3 | 4 | `rhythm_pages_test.dart`, `weekly_test.dart` | — |
| RF-27.4 | 2 | `weekly_test.dart` | — |
| RF-27.5 | 4 | `rhythm_days_test.dart`, `weekly_test.dart` | — |
| RF-27.6 | 1 | `progress_test.dart` | — |
| RF-27.7 | 7 | `rhythm_pages_test.dart`, `rhythm_sync_test.dart`, `weekly_test.dart`, `RhythmApiTest.java`, `RhythmTest.java` | — |
| RF-28.1 | 1 | `rhythm_pages_test.dart` | — |
| RF-28.2 | 3 | `month_review_test.dart`, `rhythm_days_test.dart` | — |
| RF-28.3 | 2 | `rhythm_days_test.dart`, `rhythm_pages_test.dart` | — |
| RF-28.4 | 2 | `RhythmApiTest.java`, `RhythmTest.java` | — |
| RF-28.5 | 1 | `rhythm_pages_test.dart` | — |
| RF-29.1 | 6 | `ramp_test.dart`, `rhythm_pages_test.dart`, `rhythm_sync_test.dart`, `RhythmApiTest.java`, `RhythmTest.java` | — |
| RF-29.2 | 4 | `ramp_test.dart`, `rhythm_pages_test.dart` | — |
| RF-29.3 | 2 | `ramp_test.dart`, `rhythm_pages_test.dart` | — |
| RF-29.4 | 3 | `ramp_test.dart`, `rhythm_pages_test.dart` | — |
| RF-29.5 | 2 | `ramp_test.dart`, `rhythm_pages_test.dart` | — |
| RF-30.1 | 4 | `planner_use_cases_test.dart`, `projects_page_test.dart`, `PlannerApiTest.java` | — |
| RF-30.2 | 11 | `planner_sync_test.dart`, `planner_test.dart`, `planner_use_cases_test.dart`, `projects_page_test.dart` | Falta ordenar los pasos con el dedo en un teléfono |
| RF-30.3 | 2 | `planner_test.dart`, `projects_page_test.dart` | — |
| RF-30.4 | 4 | `planner_test.dart`, `planner_use_cases_test.dart`, `projects_page_test.dart` | — |
| RF-30.5 | 3 | `planner_test.dart`, `planner_use_cases_test.dart`, `projects_page_test.dart` | — |
| RF-30.6 | 1 | `architecture_test.dart` | — |
| RF-31.1 | 5 | `planner_pages_test.dart`, `planner_use_cases_test.dart`, `PlannerApiTest.java` | — |
| RF-31.2 | 3 | `planner_pages_test.dart`, `planner_test.dart` | — |
| RF-31.3 | 1 | `planner_test.dart` | — |
| RF-31.4 | 8 | `planner_pages_test.dart`, `planner_test.dart`, `planner_use_cases_test.dart`, `PlannerApiTest.java` | — |
| RF-31.5 | 5 | `android_reminders_test.dart`, `planner_pages_test.dart`, `planner_test.dart`, `reminder_plan_test.dart`, `reminders_sync_test.dart` | Falta ver el aviso real en un teléfono |
| RF-31.6 | 4 | `planner_pages_test.dart`, `planner_use_cases_test.dart`, `PlannerApiTest.java` | — |
| RF-31.7 | 4 | `day_view_test.dart`, `planner_pages_test.dart`, `planner_test.dart` | — |
| RF-32.1 | 7 | `day_note_page_test.dart`, `day_note_test.dart`, `journal_sync_test.dart`, `JournalApiTest.java` | — |
| RF-32.2 | 1 | `day_note_page_test.dart` | — |
| RF-32.3 | 5 | `day_note_page_test.dart`, `day_note_test.dart`, `journal_sync_test.dart`, `JournalApiTest.java` | — |
| RF-32.4 | 8 | `day_note_page_test.dart`, `journal_sync_test.dart`, `JournalApiTest.java` | — |
| RF-32.5 | 1 | `day_note_page_test.dart` | — |
| RF-32.6 | 1 | `architecture_test.dart` | — |
| RF-33.1 | 6 | `month_review_test.dart`, `review_page_test.dart` | — |
| RF-33.2 | 5 | `journal_sync_test.dart`, `month_review_test.dart`, `JournalApiTest.java` | — |
| RF-33.3 | 6 | `month_review_test.dart`, `review_page_test.dart` | — |
| RF-33.4 | 1 | `review_page_test.dart` | — |
| RF-33.5 | 8 | `journal_sync_test.dart`, `month_review_test.dart`, `review_page_test.dart`, `JournalApiTest.java` | — |
| RF-33.6 | 10 | `journal_sync_test.dart`, `month_review_test.dart`, `review_page_test.dart` | — |
| RF-33.7 | 1 | `architecture_test.dart` | — |
| RF-34.1 | 7 | `memories_page_test.dart`, `memories_sync_test.dart`, `memories_test.dart`, `JournalApiTest.java` | — |
| RF-34.2 | 9 | `memories_page_test.dart`, `memories_sync_test.dart`, `memories_test.dart`, `JournalApiTest.java` | — |
| RF-34.3 | 9 | `memories_page_test.dart`, `memories_sync_test.dart`, `memories_test.dart`, `JournalApiTest.java` | Falta abrir una carta el día que toca, en un teléfono |
| RF-34.4 | 6 | `memories_page_test.dart`, `memories_sync_test.dart`, `memories_test.dart`, `JournalApiTest.java` | — |
| RF-34.5 | 9 | `memories_page_test.dart`, `year_summary_test.dart` | — |
| RF-34.6 | 6 | `memories_page_test.dart`, `memories_sync_test.dart`, `year_summary_test.dart` | — |

## Lista para el teléfono

Con la versión 18 instalada. La lista de la versión 2 también sigue pendiente (P-38).

- [ ] RNF-01 y RNF-16: con la app cerrada, Hoy aparece en menos de 2 s
- [ ] RNF-03: con TalkBack se puede marcar una tarea, elegir un ánimo y abrir «Recuerdos»; una carta cerrada no se lee
- [ ] RF-26.1: pausar una meta y reanudarla; la racha sigue igual
- [ ] RF-27.2: marcar una meta de veces por semana y ver su avance
- [ ] RF-30.2: ordenar los pasos de una meta grande con el dedo
- [ ] RF-31.5: crear una fecha especial para pasado mañana, con recuerdo 1 día antes; mañana llega con el aviso de la mañana
- [ ] RF-32.1: «Cerrar el día» toma menos de 10 segundos
- [ ] RF-34.3: escribir una carta para dentro de 7 días, el mínimo; se ofrece en Hoy ese día, y no antes
