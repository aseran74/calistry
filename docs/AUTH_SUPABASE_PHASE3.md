# Auth Supabase — Fase 3 (Calistry)

Proyecto: `https://hgljsmvuckrqnaszwyck.supabase.co`  
App web: `https://calistry.vercel.app`  
Deep link móvil: `com.alvaro.calisteniaapp://auth-callback`

Cliente Flutter usa solo la **anon / publishable key** (nunca `service_role`).

## Checklist Dashboard Supabase

### 1. Authentication → URL Configuration

**Site URL**

- `https://calistry.vercel.app`  
  **No** pongas `http://localhost:3000` como Site URL: si el `redirectTo` no está allow-listed, Supabase cae aquí y Google OAuth deja un `?code=` en el puerto equivocado (PKCE se rompe).

**Redirect URLs** (Additional Redirect URLs) — añade exactamente:

```
http://localhost:3000/**
http://localhost:3000/auth.html
http://localhost:5000/**
http://localhost:5000/auth.html
http://localhost:8080/**
http://localhost:8080/auth.html
http://127.0.0.1:3000/**
http://127.0.0.1:3000/auth.html
http://127.0.0.1:5000/**
http://127.0.0.1:5000/auth.html
http://127.0.0.1:8080/**
http://127.0.0.1:8080/auth.html
http://localhost:*/**
http://127.0.0.1:*/**
https://calistry.vercel.app/**
https://calistry.vercel.app/auth.html
https://hgljsmvuckrqnaszwyck.supabase.co/auth/v1/callback
com.alvaro.calisteniaapp://auth-callback
```

Notas:

- Flutter web (`flutter run -d chrome`) usa un puerto variable; mira la consola y añade `http://localhost:XXXX/**` + `http://localhost:XXXX/auth.html` si el wildcard no aplica.
- El callback nativo de Supabase (`…/auth/v1/callback`) debe figurar también en **Google Cloud** (Authorized redirect URIs).
- Si tras Google ves `http://localhost:3000/?code=...` sin entrar en la app: Site URL / Redirect URLs mal puestos (ver [`AUTH_GOOGLE_CALISTENIA.md`](./AUTH_GOOGLE_CALISTENIA.md)).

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
**Fase 5 (env / dart-define):** build y defaults apuntan solo a Calistry. Detalle: [`SUPABASE_ENV.md`](./SUPABASE_ENV.md).

## Fases

- **Fase 6/7:** cutover InsForge → Supabase **cerrado** (runtime/Vercel solo Calistry; datos beta InsForge abandonados).
- **Google OAuth:** provider + Client ID/Secret en Dashboard; validar redirects locales/prod (ver arriba).
