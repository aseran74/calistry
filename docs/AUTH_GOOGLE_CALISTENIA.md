# Auth con Google — Calistry (Supabase)

Checklist canónico: [`AUTH_SUPABASE_PHASE3.md`](./AUTH_SUPABASE_PHASE3.md).

## Flujo

```mermaid
sequenceDiagram
  participant App as FlutterWeb
  participant SB as SupabaseAuth
  participant G as Google

  App->>SB: signInWithOAuth(google, redirectTo=origin/auth.html)
  SB->>G: Authorize
  G->>SB: /auth/v1/callback
  SB->>App: origin/auth.html?code=...
  App->>App: auth.html reenvía a /?code=...
  App->>SB: exchange code (PKCE)
  SB->>App: session
```

## Google Cloud (OAuth Web client)

**Authorized JavaScript origins**

- `https://hgljsmvuckrqnaszwyck.supabase.co`
- `https://calistry.vercel.app`
- `http://localhost`
- `http://127.0.0.1`

**Authorized redirect URIs** (solo el callback de Supabase)

- `https://hgljsmvuckrqnaszwyck.supabase.co/auth/v1/callback`

Client ID válido: empieza por números, p. ej. `123456789012-xxxx.apps.googleusercontent.com`.

## Supabase Dashboard

### URL Configuration

- **Site URL:** `https://calistry.vercel.app` (no uses `localhost:3000` como Site URL)
- **Redirect URLs:** ver lista en `AUTH_SUPABASE_PHASE3.md`  
  Incluye el puerto exacto de `flutter run -d chrome` si no hay wildcard:
  `http://localhost:PUERTO/**` y `http://localhost:PUERTO/auth.html`

### Providers → Google

- Enable
- Client ID + Client Secret del cliente Web de Google Cloud
- Callback (solo lectura): `https://hgljsmvuckrqnaszwyck.supabase.co/auth/v1/callback`

## Error típico: `http://localhost:3000/?code=...`

Significa que Google ya autenticó, pero Supabase redirigió al **Site URL** (o a un origen distinto al de Flutter).

Causa: el `redirectTo` (`http://localhost:PUERTO/auth.html`) no estaba en Redirect URLs → fallback a Site URL → se pierde el PKCE verifier.

**Arreglo**

1. Site URL = `https://calistry.vercel.app`
2. Añade en Redirect URLs el origen/puerto exacto de la app
3. Vuelve a probar «Continuar con Google» desde ese mismo origen

## Sync `public.users`

Trigger `on_auth_user_created` → `handle_new_user()` + `ensureUserRecord` en el cliente.
