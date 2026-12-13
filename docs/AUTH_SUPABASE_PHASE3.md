# Auth Supabase — Fase 3 (Calistry)

Proyecto: `https://hgljsmvuckrqnaszwyck.supabase.co`  
App web: `https://calistry.vercel.app`  
Deep link móvil: `com.alvaro.calisteniaapp://auth-callback`

Cliente Flutter usa solo la **anon / publishable key** (nunca `service_role`).

## Checklist Dashboard Supabase

### 1. Authentication → URL Configuration

**Site URL**

- `https://calistry.vercel.app`

**Redirect URLs** (Additional Redirect URLs) — añade exactamente:

```
http://localhost:3000/**
http://localhost:5000/**
http://localhost:8080/**
http://127.0.0.1:3000/**
http://127.0.0.1:5000/**
http://127.0.0.1:8080/**
http://localhost:*/**
http://127.0.0.1:*/**
https://calistry.vercel.app/**
https://calistry.vercel.app/auth.html
https://hgljsmvuckrqnaszwyck.supabase.co/auth/v1/callback
com.alvaro.calisteniaapp://auth-callback
```

Notas:

- Flutter web (`flutter run -d chrome`) usa un puerto variable; si el wildcard de puerto no está disponible en tu plan/UI, añade el puerto concreto que muestre la consola (`http://localhost:XXXX/auth.html` y `http://localhost:XXXX/**`).
- El callback nativo de Supabase (`…/auth/v1/callback`) debe figurar también en **Google Cloud** (Authorized redirect URIs).

### 2. Authentication → Providers → Google

No se puede activar solo por MCP; hazlo en el Dashboard:

1. [Google Cloud Console](https://console.cloud.google.com/) → APIs & Services → Credentials → OAuth 2.0 Client ID (tipo Web).
2. **Authorized JavaScript origins** (ejemplos):
   - `http://localhost`
   - `http://127.0.0.1`
   - `https://calistry.vercel.app`
   - `https://hgljsmvuckrqnaszwyck.supabase.co`
3. **Authorized redirect URIs**:
   - `https://hgljsmvuckrqnaszwyck.supabase.co/auth/v1/callback`
4. Copia **Client ID** y **Client Secret**.
5. Supabase → Authentication → Providers → **Google** → Enable → pega Client ID/Secret → Save.
6. (Opcional) Authentication → Providers → **Email** → Enable sign-ups / confirm email según quieras.

### 3. Sync `public.users`

- Trigger DB `on_auth_user_created` → `handle_new_user()` (Fase 1).
- Cliente: `ensureUserRecord` + `hydrateSessionRole` tras login / OAuth / bootstrap.

## Cómo probar en local

```powershell
cd c:\Proyectos\Caliosteniaflutter
flutter pub get
flutter run -d chrome
# Defaults ya apuntan a Supabase; override opcional:
# flutter run -d chrome `
#   --dart-define=API_BASE_URL=https://hgljsmvuckrqnaszwyck.supabase.co `
#   --dart-define=API_ANON_KEY=<anon_key>
```

1. **Email**: en `/login` → «¿No tienes cuenta? Regístrate» → crear cuenta → entrar.
2. **Google**: «Continuar con Google» → debe volver a la app autenticado (web: redirect a `auth.html` → index).
3. **Sign out / refresh**: cerrar sesión y reabrir; la sesión se recupera vía storage Supabase + `AuthStorage`.
4. **Móvil**: `flutter run` en device/emulator; deep link `com.alvaro.calisteniaapp://auth-callback` (AndroidManifest + iOS `CFBundleURLTypes`).

## Vercel

`vercel.json` incluye `--dart-define=API_BASE_URL` / `API_ANON_KEY` / `APP_WEB_BASE_URL` hacia Supabase (anon).  
Cutover de producto / deprecación InsForge sigue siendo **Fase 5** si hay dependencias residuales; el build web de Calistry ya habla solo con Supabase.

## Pendiente Fase 4 / 5

- **Fase 4**: migrar datos / APIs restantes, RLS smoke tests, admin_web deploy si aplica.
- **Fase 5**: cutover prod definitivo, DNS/dominio, apagar InsForge, monitorización.
