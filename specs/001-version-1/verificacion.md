# Verificación de la versión 1

Fecha: 2026-12-26. Resume cómo se comprobó cada requisito de `spec.md`.

El nombre de cada prueba lleva el número de su criterio. Para ver las de RF-05.3, por ejemplo, busca `rf05.3` en `app/` y `rf05_3` en `backend/`.

## Requisitos no funcionales

| Requisito | Resultado | Cómo se comprobó |
| --- | --- | --- |
| RNF-01 Hoy abre en menos de 2 s | Cumple | Comprobado a simple vista por la persona en su teléfono (2026-12-27); sin medición exacta |
| RNF-02 Consultas en menos de 300 ms | Cumple | 50 personas a la vez, ver «Medida del servidor» |
| RNF-03 Accesibilidad | Cumple, también con TalkBack | Pruebas `rnf03` de contraste, tamaño táctil y etiquetas; imágenes con texto al 200 % |
| RNF-04 Dominio con 90 % de cobertura | Cumple | La CI falla por debajo de 90 %. En la app es 98,8 % |
| RNF-05 Registros sin datos privados | Cumple | Pruebas `rnf05`. En el servidor real, ninguna línea con correos ni tokens |
| RNF-06 Android 8 o superior | Cumple | `minSdk = 26`, compilado en la CI |
| RNF-07 Textos en archivos de idioma | Cumple | Búsqueda de textos fijos en los widgets: ninguno |
| RNF-08 Entrega continua | Cumple | Cada cambio en `main` publica la imagen y el APK |

### Medida del servidor

Flujo «Rendimiento» de GitHub Actions, con el servidor limitado a 2 procesadores y 768 MB. Son 50 personas que piden sin pausas durante 30 s, cada una con 8 metas y un año de registros. Es más exigente que el uso real, porque nadie marca metas sin parar.

| Consulta | Peticiones | Mediana | Percentil 95 |
| --- | --- | --- | --- |
| Bajar una página de cambios | 1461 | 107 ms | 233 ms |
| Buscar cambios | 7274 | 91 ms | 206 ms |
| Marcar una meta | 5809 | 100 ms | 215 ms |

No incluye el tiempo de internet entre el teléfono y el servidor. Se repite con `backend/carga/medir.sh <imagen>` o desde GitHub Actions.

## Criterios de aceptación

Los 75 criterios tienen al menos una prueba automática. Algunos dependen además del teléfono y necesitan una comprobación manual.

| Criterio | Pruebas | Dónde | Comprobación manual |
| --- | --- | --- | --- |
| RF-01.1 | 20 | `app_test.dart`, `auth_bloc_test.dart`, `auth_repository_test.dart`, `AuthApiTest.java`, `AuthServiceTest.java`, `EmailTest.java`, `RawPasswordTest.java` | — |
| RF-01.2 | 7 | `app_test.dart`, `auth_bloc_test.dart`, `auth_repository_test.dart`, `AuthApiTest.java`, `GoogleApiTest.java`, `AuthServiceTest.java` | — |
| RF-01.3 | 5 | `auth_repository_test.dart`, `AuthServiceTest.java`, `RefreshSessionTest.java` | — |
| RF-01.4 | 7 | `app_test.dart`, `auth_bloc_test.dart`, `auth_repository_test.dart`, `sync_cubit_test.dart`, `AuthServiceTest.java`, `RefreshSessionTest.java` | — |
| RF-01.5 | 17 | `app_test.dart`, `auth_bloc_test.dart`, `auth_repository_test.dart`, `local_data_test.dart`, `photos_test.dart`, `reminders_page_test.dart`, `settings_page_test.dart`, `sync_cubit_test.dart`, `sync_indicator_test.dart`, `AuthApiTest.java`, `AuthServiceTest.java`, `RefreshSessionTest.java` | — |
| RF-01.6 | 10 | `app_test.dart`, `auth_bloc_test.dart`, `auth_repository_test.dart`, `AccountApiTest.java`, `GoalPersistenceTest.java`, `PhotoTest.java` | — |
| RF-01.7 | 8 | `AuthApiTest.java`, `AuthServiceTest.java`, `RefreshSessionTest.java` | — |
| RF-01.8 | 14 | `app_test.dart`, `auth_bloc_test.dart`, `auth_repository_test.dart`, `credentials_page_test.dart`, `GoogleApiTest.java`, `GoogleIdTokensTest.java` | Hecha: la persona entró con Google en su teléfono (2026-12-26) |
| RF-01.9 | 5 | `app_test.dart`, `auth_bloc_test.dart`, `auth_repository_test.dart`, `GoogleApiTest.java` | — |
| RF-01.10 | 6 | `app_test.dart`, `auth_bloc_test.dart`, `auth_repository_test.dart`, `GoogleApiTest.java` | — |
| RF-02.1 | 3 | `coach_pages_test.dart`, `guide_test.dart`, `preferences_repository_test.dart` | — |
| RF-02.2 | 4 | `coach_bloc_test.dart`, `coach_pages_test.dart` | — |
| RF-02.3 | 3 | `guide_test.dart` | — |
| RF-02.4 | 1 | `guide_test.dart` | — |
| RF-03.1 | 7 | `goal_form_bloc_test.dart`, `GoalApiTest.java`, `GoalServiceTest.java`, `GoalTest.java` | — |
| RF-03.2 | 8 | `goal_form_bloc_test.dart`, `goal_pages_test.dart`, `goal_test.dart`, `CheckInTest.java`, `GoalTest.java`, `ScheduleTest.java` | — |
| RF-03.3 | 2 | `GoalApiTest.java`, `GoalTest.java` | — |
| RF-03.4 | 4 | `goal_form_bloc_test.dart` | — |
| RF-03.5 | 4 | `goals_repository_test.dart`, `GoalApiTest.java`, `GoalServiceTest.java`, `GoalTest.java` | — |
| RF-04.1 | 3 | `day_plan_test.dart`, `today_page_test.dart` | — |
| RF-04.2 | 6 | `goals_repository_test.dart`, `today_bloc_test.dart`, `today_page_test.dart`, `GoalApiTest.java`, `GoalServiceTest.java` | Hecha (2026-12-27): el toque responde al instante en el teléfono |
| RF-04.3 | 4 | `goals_repository_test.dart`, `today_bloc_test.dart`, `today_page_test.dart` | — |
| RF-04.4 | 2 | `day_plan_test.dart`, `today_page_test.dart` | — |
| RF-04.5 | 6 | `goals_repository_test.dart`, `day_plan_test.dart`, `today_bloc_test.dart`, `today_page_test.dart`, `CheckInTest.java` | — |
| RF-04.6 | 4 | `goal_test.dart`, `today_bloc_test.dart` | — |
| RF-05.1 | 1 | `goal_test.dart` | — |
| RF-05.2 | 2 | `goal_test.dart`, `CheckInTest.java` | — |
| RF-05.3 | 1 | `goal_test.dart` | — |
| RF-05.4 | 1 | `goal_test.dart` | — |
| RF-05.5 | 4 | `goal_test.dart`, `GoalTest.java` | — |
| RF-05.6 | 4 | `goal_test.dart`, `goals_repository_test.dart`, `receive_test.dart`, `GoalTest.java` | — |
| RF-06.1 | 8 | `reminder_plan_test.dart`, `reminders_page_test.dart`, `reminders_sync_test.dart`, `settings_page_test.dart`, `dos_telefonos_test.dart`, `ReminderTest.java` | — |
| RF-06.2 | 1 | `reminders_page_test.dart` | — |
| RF-06.3 | 3 | `reminder_plan_test.dart`, `reminders_page_test.dart` | Hecha (2026-12-27): con todo cumplido, esa noche no hay aviso |
| RF-06.4 | 1 | `reminders_page_test.dart` | Hecha (2026-12-27): el aviso llega sin internet y después de reiniciar |
| RF-06.5 | 1 | `reminders_page_test.dart` | — |
| RF-06.6 | 2 | `reminders_page_test.dart` | — |
| RF-06.7 | 2 | `reminders_page_test.dart` | — |
| RF-06.8 | 4 | `android_reminders_test.dart`, `reminder_plan_test.dart`, `reminders_page_test.dart` | — |
| RF-06.9 | 2 | `android_reminders_test.dart`, `reminder_plan_test.dart` | — |
| RF-07.1 | 3 | `goal_form_bloc_test.dart`, `goal_pages_test.dart` | Hecha (2026-12-27): tomar una foto con la cámara |
| RF-07.2 | 3 | `phone_photo_picker_test.dart`, `PhotoTest.java` | — |
| RF-07.3 | 5 | `goal_form_bloc_test.dart`, `PhotoTest.java` | — |
| RF-07.4 | 3 | `goal_pages_test.dart`, `photos_test.dart` | — |
| RF-07.5 | 3 | `GoalServiceTest.java`, `PhotoTest.java` | — |
| RF-08.1 | 1 | `goal_pages_test.dart` | — |
| RF-08.2 | 9 | `goal_pages_test.dart`, `goal_test.dart`, `goals_repository_test.dart`, `GoalServiceTest.java`, `GoalTest.java` | — |
| RF-08.3 | 5 | `PurgeTest.java`, `GoalServiceTest.java`, `PhotoTest.java` | — |
| RF-09.1 | 3 | `CoachApiTest.java`, `CoachTest.java` | — |
| RF-09.2 | 5 | `coach_repository_test.dart`, `GroqCoachTest.java`, `CoachTest.java` | — |
| RF-09.3 | 4 | `coach_bloc_test.dart`, `coach_pages_test.dart`, `CoachApiTest.java` | — |
| RF-09.4 | 9 | `coach_bloc_test.dart`, `coach_pages_test.dart`, `coach_repository_test.dart`, `GroqCoachTest.java` | — |
| RF-09.5 | 7 | `coach_bloc_test.dart`, `coach_pages_test.dart`, `coach_repository_test.dart`, `CoachApiTest.java`, `GroqCoachTest.java`, `CoachServiceTest.java` | — |
| RF-10.1 | 5 | `coach_bloc_test.dart`, `coach_pages_test.dart`, `coach_repository_test.dart`, `CoachApiTest.java`, `GroqCoachTest.java` | — |
| RF-10.2 | 1 | `coach_pages_test.dart` | — |
| RF-10.3 | 7 | `coach_bloc_test.dart`, `coach_pages_test.dart`, `CoachApiTest.java`, `CoachServiceTest.java` | — |
| RF-11.1 | 5 | `preferences_repository_test.dart`, `today_bloc_test.dart` | — |
| RF-11.2 | 1 | `today_page_test.dart` | — |
| RF-12.1 | 14 | `goals_repository_test.dart`, `send_test.dart`, `sync_cubit_test.dart`, `dos_telefonos_test.dart`, `GoalServiceTest.java`, `SyncTest.java` | Hecha (2026-12-27): marcar en modo avión y ver el cambio al reconectar |
| RF-12.2 | 11 | `receive_test.dart`, `sync_cubit_test.dart`, `sync_indicator_test.dart`, `dos_telefonos_test.dart`, `ReminderTest.java`, `SyncTest.java` | — |
| RF-12.3 | 4 | `sync_cubit_test.dart`, `sync_indicator_test.dart` | — |
| RF-13.1 | 2 | `settings_page_test.dart` | — |
| RF-13.2 | 1 | `settings_page_test.dart` | — |
| RF-14.1 | 2 | `month_test.dart` | — |
| RF-14.2 | 4 | `month_page_test.dart`, `month_test.dart` | — |
| RF-14.3 | 6 | `month_page_test.dart`, `month_test.dart` | — |
| RF-14.4 | 2 | `month_page_test.dart`, `month_test.dart` | — |
| RF-14.5 | 1 | `month_page_test.dart` | — |
| RF-15.1 | 4 | `sol_scene_test.dart`, `today_page_test.dart` | — |
| RF-15.2 | 2 | `sol_scene_test.dart`, `credentials_page_test.dart` | — |
| RF-15.3 | 2 | `today_page_test.dart` | — |
| RF-15.4 | 1 | `credentials_page_test.dart` | — |
| RF-15.5 | 1 | `credentials_page_test.dart` | — |
| RF-15.6 | 1 | `sol_scene_test.dart` | — |
| RF-15.7 | 2 | `icon_test.dart` | Hecha (2026-12-27): el icono se ve bien en la pantalla de inicio |

## Lista para el teléfono

La persona la dio por buena con el APK 8 en su teléfono (2026-12-27).

- [x] RNF-01: con la app cerrada, Hoy aparece en menos de 2 s
- [x] RNF-03: con TalkBack se puede marcar una meta y crear otra
- [x] RF-04.2: el toque responde al instante
- [x] RF-06.3: con todo cumplido, esa noche no hay aviso
- [x] RF-06.4: el aviso llega en modo avión, y también después de reiniciar el teléfono
- [x] RF-07.1: tomar una foto con la cámara y verla en la meta
- [x] RF-12.1: marcar en modo avión y ver el cambio enviado al reconectar
- [x] RF-15.7: el icono se ve bien en la pantalla de inicio
