# Calistenia App

App Flutter de calistenia con ejercicios, rutinas y progreso. Backend: **Supabase (Calistry)**.

## Raíz del proyecto

Todo el código vive bajo **`C:\Proyectos\Caliosteniaflutter`** (esta carpeta).  
Ahí es donde debes abrir el workspace en el IDE y donde arrancas **la app principal** (`flutter run`).

## Web desde la raíz: landing, login y tres dashboards

Desde **`C:\Proyectos\Caliosteniaflutter`** puedes levantar **la misma app** en Chrome.

- **Portada (solo web):** ruta **`/welcome`**. En el navegador verás **`#/welcome`** (estrategia **hash**), igual que en `flutter run -d chrome`; en **Vercel** la URL por defecto queda así y no hace falta rewrite por ruta. **`/`** redirige a la landing. Mientras hidrata la sesión puedes quedarte en la portada (no obliga a pasar solo por `/auth-loading`). Landing con enlaces a **Entrar** (`/login`).
- **Login:** `/login`
- Tras iniciar sesión, el destino depende del **rol** en la tabla `users` (el rol se hidrata en login, ver `hydrateSessionRole`):

| Rol (`users.role`) | Pantalla principal |
|--------------------|--------------------|
| **`admin`** o **`moderator`** | Panel de administración (`/admin`, `AdminDashboardScreen`) — solo en **web** (`kIsWeb`). |
| **`teacher`** (y no admin en web) | Espacio de profesor (`/teacher` y rutas de alumnos, grupos, ejercicios, etc.). |
| **`user`** / alumno (u otros) | Dashboard en **`#/user`**. En **web** con ventana ≥ **900px** de ancho: **sidebar** izquierdo + área de contenido; si la ventana es más estrecha o es móvil, se mantiene la **barra inferior** (misma navegación). Rutas: `/user/exercises`, `/user/routines`, etc. |

Comando típico:

```bash
flutter pub get
flutter run -d chrome
# Override opcional (defaults ya apuntan a Calistry):
# flutter run -d chrome --dart-define=API_BASE_URL=https://hgljsmvuckrqnaszwyck.supabase.co --dart-define=API_ANON_KEY=<anon_key>
```

Detalle de variables: **[`docs/SUPABASE_ENV.md`](docs/SUPABASE_ENV.md)**.

La lógica de redirección está en `lib/core/router/app_router.dart`; en web, admin/moderador no usan el shell de alumno porque `auth.isAdmin` es verdadero solo en web (`lib/features/auth/presentation/providers/auth_controller.dart`).

### `admin_web/` (opcional)

Carpeta **`admin_web/`**: subproyecto Flutter web **alternativo** con otra estructura de código. **No hace falta** para el flujo unificado anterior: la raíz ya incluye un panel admin integrado. Si aún lo usas, ver **[`admin_web/README.md`](admin_web/README.md)**.

## Requisitos

- Flutter 3.19+
- Proyecto Supabase Calistry (`hgljsmvuckrqnaszwyck`)

## Configuración

1. **Clave anónima (anon key)**  
   Defaults en `lib/core/config/api_config.dart`. Override:

   ```bash
   flutter run --dart-define=API_BASE_URL=https://hgljsmvuckrqnaszwyck.supabase.co --dart-define=API_ANON_KEY=<anon_key>
   ```

2. **Backend**  
   Esquema y RLS en el proyecto Supabase Calistry (migraciones SQL en `sql/` / fases documentadas). Storage bucket típico: `exercises-media`.

3. **Deploy Vercel**  
   `vercel.json` inyecta `API_BASE_URL`, `API_ANON_KEY` y `APP_WEB_BASE_URL` vía `--dart-define` hacia Calistry. Ver [`docs/SUPABASE_ENV.md`](docs/SUPABASE_ENV.md).

## Ejecutar (app principal, desde la raíz)

En **`C:\Proyectos\Caliosteniaflutter`**:

```bash
flutter pub get
flutter run                    # dispositivo por defecto (móvil / escritorio)
flutter run -d chrome          # web: login único y dashboard según rol (ver arriba)
```

## Android (APK / AAB)

- **applicationId / namespace:** `com.alvaro.calisteniaapp`
- **versión:** `pubspec.yaml` (`versionName+versionCode`, p.ej. `1.8.2+12`)
- **OAuth deep link:** `com.alvaro.calisteniaapp://auth-callback` (intent-filters en `AndroidManifest.xml`; Google OAuth se configura después)
- **permisos:** `INTERNET` + `ACCESS_NETWORK_STATE`
- **release:** R8 minify + shrinkResources (`android/app/build.gradle.kts`); firma vía `android/key.properties`

```bash
flutter pub get
# APK de prueba
flutter build apk --release
# AAB para Play Console (cuando toque producción)
flutter build appbundle --release
```

Salidas típicas: `build/app/outputs/flutter-apk/app-release.apk` y `build/app/outputs/bundle/release/app-release.aab`.
**No publicar en Play Store** hasta tener Google OAuth listo.

## Estructura (Pantallas de ejercicios)

- **ExercisesScreen**: lista en grid 2 columnas, filtros por categoría/dificultad, búsqueda con debounce 300 ms, paginación 20 ítems, shimmer de carga.
- **ExerciseDetailScreen**: Hero desde la card, sección de media (video o GIF), descripción, músculos, botón favorito, “Agregar a rutina”.

Estado con Riverpod; API en `lib/core/api/api_client.dart` (PostgREST / Auth Supabase).
