# Fase 6 — Migración InsForge → Supabase calistry

## Resultado

Migración de usuarios de negocio **completada** desde backup InsForge (`20261208_072022.sql.gz`).  
El resto de tablas de negocio en origen estaba **vacío** (0 filas). Storage media: **0 objects**.

Detalle: `INVENTORY.md` · estado operativo: `STATUS.md`.

## Qué se migró

| Destino | Filas | Notas |
|---------|------:|-------|
| `auth.users` + `auth.identities` | +2 | UUIDs InsForge conservados |
| `public.users` | +2 | `alvaroserr@…` admin, `local.dev@…` user |
| Otras `public.*` | 0 | Origen vacío en dump 2026-12-08 |
| `storage.objects` | 0 | Origen vacío; bucket `exercises-media` ya en calistry |

Catálogo demo (10 exercises) ya existía en calistry por seed repo — no viene del dump InsForge.

## Auth pendientes / passwords

- Hashes InsForge **no** se usan en GoTrue.
- Reset: Dashboard Authentication → recovery / magic link, o “Olvidé contraseña” en la app.
- `alvaroserr@gmail.com` (Google en origen): re-login cuando se configure Google OAuth (**no ahora**).
- Usuario test solo-auth `protect_role_test_…@example.com`: **no migrado** (sin fila `public.users`).

## InsForge (lectura)

- Proyecto **paused** desde 2026-12-08 (`paused_reason: manual`).
- `projects restore` → `RESTORE_DISABLED` (wind-down InsForge).
- Datos vía `npx @insforge/cli@0.2.8 backups latest` (URL firmada S3).
- Dump local en `exports/` (**gitignored**).

## Scripts

| Script | Uso |
|--------|-----|
| `scripts/phase6_export_insforge.ps1` | Export live (requiere OSS UP) |
| `scripts/phase6_create_auth_users.mjs` | Admin API local (`SERVICE_ROLE`, no commit) |
| `scripts/phase6_import_public.mjs` | Upsert public.* vía PostgREST |
| `scripts/phase6_copy_storage.ps1` / `.mjs` | Copiar media si hay objetos |

## Siguiente

- **Fase 7:** cutover app → calistry.
- **Google OAuth** al final.
- No apagar InsForge deliberadamente más allá del estado paused actual; conservar el dump local como rollback de usuarios.
