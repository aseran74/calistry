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

`vercel.json` fija el `buildCommand` con:

```text
--dart-define=API_BASE_URL=https://hgljsmvuckrqnaszwyck.supabase.co
--dart-define=API_ANON_KEY=<anon_jwt>
--dart-define=APP_WEB_BASE_URL=https://calistry.vercel.app
```

Tras un redeploy, el preview/producción habla solo con Calistry.

### Checklist opcional (Vercel Dashboard)

Si prefieres no hardcodear la key en `vercel.json`:

1. Project → Settings → Environment Variables  
   - `API_BASE_URL` = `https://hgljsmvuckrqnaszwyck.supabase.co`  
   - `API_ANON_KEY` = anon JWT  
   - `APP_WEB_BASE_URL` = `https://calistry.vercel.app`
2. Ajusta `buildCommand` para expandir env en el shell, por ejemplo:
   ```bash
   flutter build web --release \
     --dart-define=API_BASE_URL=$API_BASE_URL \
     --dart-define=API_ANON_KEY=$API_ANON_KEY \
     --dart-define=APP_WEB_BASE_URL=$APP_WEB_BASE_URL
   ```
3. Redeploy Preview + Production.

## Auth / redirects

Ver [AUTH_SUPABASE_PHASE3.md](./AUTH_SUPABASE_PHASE3.md). Google OAuth se configura en el Dashboard (no en esta fase de env).

## Estado fases

- **Fase 6/7:** cutover a Calistry cerrado; datos InsForge beta abandonados.
- **Pendiente:** Google OAuth + release a stores/producción.
