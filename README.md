# Mis metas

[![CI y CD](https://github.com/Elvis-David-Quinteros-Siles/mis-metas/actions/workflows/cd.yml/badge.svg?branch=main)](https://github.com/Elvis-David-Quinteros-Siles/mis-metas/actions/workflows/cd.yml)

App Android para recordar y cumplir metas diarias en unos 10 segundos: abrir, marcar y cerrar. La acompaña Sol, un personaje que despierta y celebra contigo.

Funciona sin internet, sincroniza varios teléfonos con un servidor propio y nunca regaña por un día sin cumplir.

**[Descargar la app y ver más capturas](https://edqs.online/projects/mis-metas)** · Android 8 o superior

<p>
  <img src="app/test/goldens/hoy_claro.png" width="190" alt="Hoy, con Sol y las metas del día">
  <img src="app/test/goldens/mes_claro.png" width="190" alt="Tu mes, con un anillo por meta">
  <img src="app/test/goldens/planta_claro.png" width="190" alt="Tu planta, que crece con cada día cumplido">
  <img src="app/test/goldens/recuerdos_cartas_claro.png" width="190" alt="Recuerdos, con cartas cerradas hasta su fecha">
</p>

## Qué hace

- **Metas a tu ritmo:** por días, varias veces por semana, con cantidad o con tiempo. También hábitos para dejar y metas que suben poco a poco.
- **Días difíciles:** una versión mínima, descansos, «Hoy no puedo» y pausas que no rompen la racha.
- **Avance:** rachas, calendario, «Tu mes», una planta que nunca se marchita, logros, premios y retos.
- **Planes:** metas grandes con pasos, tareas, fechas especiales y «Preparar mañana».
- **Reflexión:** nota y ánimo del día, revisión del mes, cartas para más adelante y resumen del año.
- **Avisos y temporizador:** se programan en el teléfono.
- **IA opcional:** propone metas, conversa y ordena el día. Nada se guarda sin que la persona lo acepte, y no recibe notas, planes ni cartas.
- **Accesibilidad:** tema claro y oscuro, lector de pantalla y texto al 200 %.

## Cómo está hecho

| Parte | Tecnología |
| --- | --- |
| App | Flutter, BLoC y base local Drift |
| Servidor | Java 25, Spring Boot 4, GraphQL y PostgreSQL |
| Fotos | Disco o almacén S3 privado |
| Entrega | GitHub Actions, Docker Hub y APK |

- **Arquitectura hexagonal:** el dominio no depende de ningún framework. ArchUnit lo comprueba en el servidor, y una prueba propia, en la app.
- **Primero el teléfono:** cada acción se guarda en la base local y después se sincroniza con operaciones que se pueden repetir sin duplicar nada.
- **Pruebas:** más de 1000 en la app y más de 400 en el servidor, además de dos teléfonos simulados contra un servidor real con cortes de conexión.

```text
app/       App Flutter, solo Android
backend/   Servidor Spring Boot
docs/      Guía y documento de origen
specs/     Especificación, plan, tareas y verificación de cada versión
```

## Probarlo en tu equipo

Necesitas Docker, Java 25, Flutter 3.50.4, el SDK de Android y un teléfono con Android 8 o superior.

1. Copia `.env.example` como `.env`. Cambia la contraseña de la base y crea la clave de los tokens con el comando que está en ese archivo.
2. Levanta la base de datos, desde la raíz:

   ```bash
   docker compose up -d
   ```

3. Ejecuta el servidor, desde `backend/`. En Windows, usa `.\gradlew.bat`:

   ```bash
   ./gradlew bootRun
   ```

4. Conecta el teléfono por USB y ejecuta la app, desde `app/`:

   ```bash
   flutter pub get
   dart run build_runner build
   adb reverse tcp:8080 tcp:8080
   flutter run
   ```

La IA usa respuestas fijas en desarrollo, así que no hace falta ninguna clave.

## Pruebas

| Qué | Desde | Comando |
| --- | --- | --- |
| Servidor: pruebas, arquitectura y cobertura (necesita Docker) | `backend/` | `./gradlew check` |
| App: pruebas | `app/` | `flutter test` |
| App: análisis | `app/` | `flutter analyze` |

## Documentación

- [Guía](docs/guia.md): desplegar, publicar la app, hacer copias y restaurarlas
- [Versión 1](specs/001-version-1/spec.md), [versión 2](specs/002-version-2/spec.md) y [versión 3](specs/003-version-3/spec.md): qué hace la app y por qué
- [Verificación de la versión 3](specs/003-version-3/verificacion.md): cómo se comprobó cada requisito y qué falta
- [CLAUDE.md](CLAUDE.md): reglas del proyecto y todos los comandos

## Estado

Las tres versiones están publicadas. Falta completar algunas comprobaciones en un teléfono real, anotadas en la verificación de las versiones 2 y 3. No hay versión para iOS ni para la web.

## Licencia

[MIT](LICENSE): puedes usar, cambiar y compartir el código si conservas el aviso de autoría. Las tipografías Baloo 2 y Nunito tienen su propia licencia, [OFL](app/assets/fonts/), y el logotipo de Google pertenece a Google.
