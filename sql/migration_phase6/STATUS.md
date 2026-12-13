# Estado migración / cutover (2026-12-13)

## Fase 6 — datos

| Tabla | Filas | Origen |
|-------|------:|--------|
| `public.exercises` | 10 (seed demo) | `supabase/migrations/001` / seed repo |
| resto `public.*` | 0 / schema | calistry |
| `auth.users` | beta vacío | datos InsForge **abandonados** (beta; sin export) |

`sql/supabase_cursor (2).sql` = **solo schema (DDL)**. Suficiente en calistry.

## Passwords / storage

- Passwords InsForge no migrables (beta abandonado).
- Bucket `exercises-media` existe; objetos de prod InsForge no copiados (503) — no bloquea cutover beta.

## Fase 7 — cutover **cerrada**

Runtime apunta solo a Supabase Calistry:

| Pieza | Destino |
|-------|---------|
| `ApiConfig` / `AdminConfig` | `https://hgljsmvuckrqnaszwyck.supabase.co` |
| `vercel.json` build | mismos `--dart-define` Calistry |
| App Android | `com.alvaro.calisteniaapp` + deep link `…://auth-callback` |
| Versión app | **1.8.2+12** |

Restos InsForge obvios en código de runtime (comentarios UI, header `x-insforge-ankey` en functions) limpiados. Skills/docs históricos se conservan.

## Pendiente (fuera de Fase 7)

1. **Google OAuth** (Dashboard Supabase + Google Cloud; Client Secret **no** en repo).
2. Redirects OAuth (web + `com.alvaro.calisteniaapp://auth-callback`).
3. Smoke auth Google en Android/web.
4. **Release stores / producción** (Play Store AAB, etc.) — solo cuando Google OAuth esté listo.
