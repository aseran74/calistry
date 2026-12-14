# Variables de entorno — Supabase (Calistry)

Proyecto: `https://hgljsmvuckrqnaszwyck.supabase.co`  
Solo **anon / publishable** en cliente. Nunca `service_role` en Flutter, Vercel ni admin_web.

## Variables

| Variable | Uso | Valor típico |
|----------|-----|--------------|
| `API_BASE_URL` | URL del proyecto Supabase | `https://hgljsmvuckrqnaszwyck.supabase.co` |
| `API_ANON_KEY` | JWT legacy anon (o publishable) | Dashboard → Settings → API → `anon` `public` |
| `APP_WEB_BASE_URL` | Enlaces de invitación (app principal) | `https://calistry.vercel.app` |
| `AUTH_CALLBACK_SCHEME` | Deep link móvil (opcional) | `com.alvaro.calisteniaapp` |
| `MEDIA_BUCKET` / `ADMIN_MEDIA_BUCKET` | Storage (opcional) | `exercises-media` |

Defaults en código: `lib/core/config/api_config.dart` y `admin_web/lib/core/admin_config.dart`.

## Local (app principal)

```powershell
cd c:\Proyectos\Caliosteniaflutter
flutter pub get
flutter run -d chrome
# Defaults ya apuntan a Calistry. Override:
flutter run -d chrome `
  --dart-define=API_BASE_URL=https://hgljsmvuckrqnaszwyck.supabase.co `
  --dart-define=API_ANON_KEY=<anon_jwt>
```

Móvil / escritorio: mismo patrón sin `-d chrome`.

## Local (`admin_web`)

```powershell
cd c:\Proyectos\Caliosteniaflutter\admin_web
flutter pub get
flutter run -d chrome `
  --dart-define=API_BASE_URL=https://hgljsmvuckrqnaszwyck.supabase.co `
  --dart-define=API_ANON_KEY=<anon_jwt>
```

## Vercel (Flutter web)

`vercel.json` usa un `buildCommand` corto (límite Vercel: ≤256 caracteres):

```text
chmod +x ./.flutter/bin/flutter && ./.flutter/bin/flutter config --enable-web && ./.flutter/bin/flutter pub get && ./.flutter/bin/flutter build web --release
```

No inyecta `--dart-define`: el build release usa los **defaults de** `ApiConfig` (`API_BASE_URL`, `API_ANON_KEY`, `APP_WEB_BASE_URL` → Calistry). Tras un redeploy, preview/producción habla solo con Calistry.

### Checklist opcional (Vercel Dashboard)

Si quieres override sin alargar `buildCommand` por encima de 256 chars (p. ej. rotar la anon key):

1. Project → Settings → Environment Variables (opcional; el código ya tiene defaults).
2. Evita meter el JWT completo en `vercel.json` — supera el límite de 256 del `buildCommand`.
3. Redeploy Preview + Production.

## Auth / redirects

Ver [AUTH_SUPABASE_PHASE3.md](./AUTH_SUPABASE_PHASE3.md). Google OAuth se configura en el Dashboard (no en esta fase de env).

## Estado fases

- **Fase 6/7:** cutover a Calistry cerrado; datos InsForge beta abandonados.
- **Pendiente:** Google OAuth + release a stores/producción.
