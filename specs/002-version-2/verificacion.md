# Verificación de la versión 2

Fecha: 2026-12-30. Resume cómo se comprobó cada requisito de `spec.md`, con la versión 13 de la app publicada.

El nombre de cada prueba lleva el número de su criterio. Para ver las de RF-20.5, por ejemplo, busca `rf20.5` en `app/` y `rf20_5` en `backend/`. Lo que viene de la versión 1 está en `specs/001-version-1/verificacion.md`.

## Requisitos no funcionales

| Requisito | Resultado | Cómo se comprobó |
| --- | --- | --- |
| RNF-01 Hoy abre en menos de 2 s | **Falta en un teléfono** | Una prueba calcula 10 metas con 3 años de registros en menos de 250 ms. En la versión 1 la persona lo dio por bueno en su teléfono |
| RNF-02 Consultas en menos de 300 ms | Aceptado (P-31) | Cumple en máquinas rápidas, no en lentas. Ver «Medida del servidor» |
| RNF-03 Accesibilidad | Cumple; **falta TalkBack en lo nuevo** | Pruebas `rnf03` de contraste, tamaño táctil y etiquetas; imágenes de cada pantalla con texto al 200 % |
| RNF-04 Dominio con 90 % de cobertura | Cumple | La CI falla por debajo de 90 %. En la app es 97,3 % |
| RNF-05 Registros sin datos privados | Cumple | Pruebas `rnf05`. En el servidor real, ninguna línea con correos ni tokens (2026-12-30) |
| RNF-06 Android 8 o superior | Cumple | `minSdk = 26`, compilado en la CI |
| RNF-07 Textos en archivos de idioma | Cumple | Búsqueda de textos fijos en los widgets: ninguno |
| RNF-08 Entrega continua | Cumple | Cada cambio en `main` publica la imagen y el APK |
| RNF-09 Actualizar no pierde nada | Cumple | `core_upgrade_test.dart`, con una base de la app 9. En un emulador, de la 12 a la 13 con un cambio sin enviar |
| RNF-10 La app anterior sigue funcionando | Cumple | `CompatibilidadApp8Test.java` ejecuta todas las operaciones de la app 8 |
| RNF-11 Temporizador, menos de 2 s en 60 min | **Falta en un teléfono** | Las pruebas `rf21.3` muestran que el tiempo sale de la diferencia de horas, no de contar segundos |
| RNF-12 Registros sin chat, premios, resúmenes ni códigos | Cumple | Pruebas `rnf12` y `rnf05_laConversacionNoApareceEnLosRegistros`; revisión de todo lo que escribe el servidor |

### Medida del servidor

Flujo «Rendimiento» de GitHub Actions, igual que en la versión 1: 50 personas que piden sin pausas durante 30 s, con 2 procesadores, 768 MB y un año de registros. GitHub reparte máquinas de distinta velocidad. Percentil 95 de cada ejecución, medido el 2026-12-29:

| Servidor | Máquina | Buscar cambios | Marcar una meta | Bajar una página |
| --- | --- | --- | --- | --- |
| Parte 2.4 | rápida | 222 ms | 255 ms | 292 ms |
| Parte 2.4 | lenta | 311 ms | 346 ms | 410 ms |
| Parte 2.4 | lenta | 311 ms | 340 ms | 457 ms |
| Parte 2.3 | rápida | 222 ms | 249 ms | 276 ms |
| Parte 2.3 | rápida | 203 ms | 243 ms | 223 ms |
| Parte 2.3 | lenta | 316 ms | 352 ms | 502 ms |

La parte 2.4 cumple en la máquina rápida y no en las lentas, donde la 2.3 tampoco cumplía: no hay retroceso. Son 50 personas pidiendo sin descanso, más de lo que ocurre en el uso real. La persona aceptó esta medida el 2026-12-31 (P-31).

## Copias

El 2026-12-30 se restauró la copia real de ese día en una base temporal, con `respaldo.sh --prueba`. Volvieron también los descansos, retos, premios y cantidades.

## Criterios de aceptación

Los 58 criterios tienen al menos una prueba automática. Algunos dependen además del teléfono y necesitan una comprobación manual. «Dos teléfonos» son dos copias de la app contra un servidor en marcha, en `app/test_servidor/`.

| Criterio | Pruebas | Dónde | Comprobación manual |
| --- | --- | --- | --- |
| RF-16.1 | 6 | `hard_days_page_test.dart`, `hard_days_sync_test.dart`, `hard_days_test.dart`, `HardDaysApiTest.java` | — |
| RF-16.2 | 7 | `hard_days_page_test.dart`, `hard_days_sync_test.dart`, `hard_days_test.dart`, `HardDaysApiTest.java` | — |
| RF-16.3 | 3 | `hard_days_test.dart` | — |
| RF-16.4 | 3 | `hard_days_test.dart`, `reminder_plan_test.dart` | — |
| RF-16.5 | 2 | `hard_days_page_test.dart`, `hard_days_sync_test.dart` | — |
| RF-16.6 | 6 | `hard_days_page_test.dart`, `hard_days_test.dart`, `HardDaysApiTest.java` | — |
| RF-16.7 | 4 | `hard_days_page_test.dart`, `hard_days_sync_test.dart`, `hard_days_test.dart` | — |
| RF-17.1 | 2 | `goal_history_test.dart`, `hard_days_test.dart` | — |
| RF-17.2 | 3 | `hard_days_test.dart`, `month_page_test.dart` | — |
| RF-17.3 | 1 | `goal_history_test.dart` | — |
| RF-17.4 | 1 | `goal_history_test.dart` | — |
| RF-17.5 | 1 | `architecture_test.dart` | — |
| RF-18.1 | 2 | `progress_pages_test.dart`, `progress_test.dart` | — |
| RF-18.2 | 3 | `accessibility_test.dart`, `progress_test.dart` | Hecha: imágenes de las 8 etapas aprobadas por la persona (S-93) |
| RF-18.3 | 2 | `progress_test.dart` | — |
| RF-18.4 | 3 | `progress_pages_test.dart`, `progress_test.dart` | — |
| RF-18.5 | 11 | `dos_telefonos_test.dart`, `progress_pages_test.dart`, `progress_sync_test.dart`, `ProgressApiTest.java` | — |
| RF-18.6 | 1 | `progress_pages_test.dart` | — |
| RF-18.7 | 2 | `accessibility_test.dart`, `progress_pages_test.dart` | — |
| RF-19.1 | 5 | `progress_pages_test.dart`, `progress_sync_test.dart`, `progress_test.dart`, `ProgressApiTest.java` | — |
| RF-19.2 | 1 | `progress_test.dart` | — |
| RF-19.3 | 1 | `progress_pages_test.dart` | — |
| RF-19.4 | 5 | `progress_pages_test.dart`, `progress_sync_test.dart`, `progress_test.dart`, `ProgressApiTest.java` | — |
| RF-19.5 | 4 | `progress_cubit_test.dart`, `progress_pages_test.dart`, `ProgressApiTest.java` | — |
| RF-20.1 | 7 | `amount_page_test.dart`, `amount_sync_test.dart`, `amount_test.dart`, `AmountApiTest.java`, `AmountTest.java` | — |
| RF-20.2 | 5 | `amount_page_test.dart`, `amount_test.dart`, `AmountApiTest.java`, `AmountTest.java` | — |
| RF-20.3 | 8 | `amount_page_test.dart`, `amount_sync_test.dart`, `amount_test.dart`, `AmountTest.java` | — |
| RF-20.4 | 3 | `amount_test.dart`, `AmountTest.java` | — |
| RF-20.5 | 4 | `amount_sync_test.dart`, `AmountApiTest.java` | Hecha: dos teléfonos simulados contra el servidor, con cortes al azar |
| RF-20.6 | 3 | `amount_sync_test.dart`, `amount_test.dart`, `AmountApiTest.java` | — |
| RF-21.1 | 3 | `amount_sync_test.dart`, `amount_test.dart`, `AmountTest.java` | — |
| RF-21.2 | 5 | `android_timer_alarm_test.dart`, `focus_page_test.dart`, `timer_test.dart` | — |
| RF-21.3 | 4 | `android_timer_alarm_test.dart`, `timer_test.dart` | Hecha en un emulador, con la app cerrada (2026-12-27). Falta en un teléfono, junto con RNF-11 |
| RF-21.4 | 8 | `android_timer_alarm_test.dart`, `focus_page_test.dart`, `timer_test.dart` | Hecha en un emulador (2026-12-27). Falta en un teléfono |
| RF-21.5 | 3 | `focus_page_test.dart`, `timer_test.dart` | — |
| RF-21.6 | 1 | `focus_page_test.dart` | Hecha en un emulador (2026-12-27). Falta en un teléfono |
| RF-21.7 | 3 | `focus_page_test.dart`, `sounds_test.dart` | Hecha en un emulador (2026-12-27). Falta en un teléfono |
| RF-21.8 | 3 | `focus_page_test.dart`, `timer_test.dart` | — |
| RF-22.1 | 4 | `amount_page_test.dart`, `amount_sync_test.dart`, `amount_test.dart` | — |
| RF-22.2 | 1 | `amount_test.dart` | — |
| RF-22.3 | 2 | `amount_page_test.dart` | — |
| RF-22.4 | 1 | `amount_page_test.dart` | Hecha: leídas las 31 frases, todas propias (2026-12-30) |
| RF-23.1 | 3 | `companion_pages_test.dart`, `companion_use_cases_test.dart` | — |
| RF-23.2 | 6 | `companion_data_test.dart`, `companion_use_cases_test.dart`, `CompanionApiTest.java`, `CompanionServiceTest.java` | Hecha con el modelo real (2026-12-29) |
| RF-23.3 | 11 | `companion_data_test.dart`, `companion_pages_test.dart`, `companion_use_cases_test.dart`, `CompanionApiTest.java`, `CompanionServiceTest.java`, `GroqCompanionTest.java` | Hecha en un emulador: aceptar una propuesta y rechazar otra (2026-12-29) |
| RF-23.4 | 6 | `companion_data_test.dart`, `companion_pages_test.dart`, `companion_use_cases_test.dart`, `CompanionApiTest.java`, `CompanionServiceTest.java`, `GroqCompanionTest.java` | — |
| RF-23.5 | 5 | `companion_pages_test.dart`, `CompanionApiTest.java`, `GoalWeekTest.java`, `GroqCompanionTest.java` | Hecha en un emulador (2026-12-29) |
| RF-23.6 | 14 | `companion_data_test.dart`, `companion_pages_test.dart`, `companion_use_cases_test.dart`, `CompanionApiTest.java`, `CompanionServiceTest.java`, `GoalWeekTest.java`, `GroqCompanionTest.java` | Hecha en un emulador (2026-12-29) |
| RF-23.7 | 6 | `companion_data_test.dart`, `companion_pages_test.dart`, `CompanionApiTest.java`, `CompanionServiceTest.java` | — |
| RF-23.8 | 10 | `companion_pages_test.dart`, `companion_use_cases_test.dart`, `CompanionServiceTest.java`, `GroqCompanionTest.java` | Hecha en un emulador, sin internet (2026-12-29) |
| RF-23.9 | 2 | `companion_pages_test.dart`, `companion_use_cases_test.dart` | — |
| RF-24.1 | 10 | `auth_repository_test.dart`, `recover_page_test.dart`, `RecoveryApiTest.java`, `SmtpMailTest.java` | Hecha: el correo real llegó a la bandeja de entrada (2026-12-27) |
| RF-24.2 | 8 | `recover_page_test.dart`, `PasswordResetTest.java`, `RandomRecoveryCodesTest.java`, `RecoveryApiTest.java` | — |
| RF-24.3 | 5 | `auth_repository_test.dart`, `recover_page_test.dart`, `RecoveryApiTest.java` | — |
| RF-24.4 | 3 | `recover_page_test.dart`, `RecoveryApiTest.java` | — |
| RF-24.5 | 2 | `recover_page_test.dart`, `RecoveryApiTest.java` | — |
| RF-24.6 | 2 | `RecoveryApiTest.java`, `SmtpMailTest.java` | — |
| RF-24.7 | 1 | `recover_page_test.dart` | — |

## Lista para el teléfono

Con la versión 13 instalada. La prueba larga se puede dejar sola una hora.

- [ ] RNF-01: con la app cerrada, Hoy aparece en menos de 2 s
- [ ] RNF-03: con TalkBack se puede sumar en una meta con cantidad, usar «Hoy no puedo» y leer «Tu planta»
- [ ] RNF-11: poner una meta de 60 minutos, empezar a la vez el temporizador y un cronómetro en otro aparato, y apagar la pantalla. El aviso llega a los 60:00, con menos de 2 s de diferencia. Necesita «Hora exacta» permitida (S-80)
- [ ] RF-21.3: con el temporizador en marcha, recibir una llamada y cerrar la app; al volver, el tiempo es correcto
- [ ] RF-21.4: el aviso final suena o vibra, y la meta queda cumplida
- [ ] RF-21.6: en el modo enfoque la pantalla no se apaga; al salir, sí
- [ ] RF-21.7: el sonido de fondo se repite sin cortes y se detiene al salir
