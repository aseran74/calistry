# Fase 6 — Migración de datos InsForge → Supabase calistry

## Veredicto sobre `sql/supabase_cursor (2).sql`

**Solo DDL (schema).** Cabecera explícita:

> `InsForge 20261208_072022 -> Supabase. Solo estructura, proyecto vacio de pruebas.`

- **0** `INSERT` / `COPY`
- ~1133 líneas: enums, tablas, FKs, funciones, índices, RLS, policies
- Ya aplicado en **Fase 1** (adaptado en `sql/supabase_calistry_phase1_*.sql`)

**No contiene filas de negocio** (users, exercises productivos, rutinas, chat, media metadata, etc.).

## Fuentes de datos evaluadas

| Fuente | Estado |
|--------|--------|
| `sql/supabase_cursor (2).sql` | Schema only |
| InsForge `f7s8x5nh` (CLI/`rest`) | **503** — `No backend services available` |
| MCP `user-insforge` | Error / needsAuth (subagente no puede `mcp_auth`) |
| Dumps/CSV/backups en repo | **No hay** |
| `supabase/migrations/001_*.sql` | Seed demo: **10 ejercicios** (sin UUIDs fijos de prod) |
| Historial agentes | `alvaroserr@gmail.com` era admin en InsForge; UUID no capturado |

## Qué se puede hacer ahora (sin InsForge)

1. Schema calistry: ya listo (Fase 1).
2. Seed bootstrap de catálogo: `02_seed_exercises_from_repo.sql` (10 ejercicios demo).
3. Pipeline listo para cuando haya export: scripts en `scripts/` + SQL de verificación.

## Orden FK-safe (cuando haya datos)

1. Crear `auth.users` (mismos UUIDs) vía **Admin API** (`SUPABASE_SERVICE_ROLE_KEY` en env local — **nunca commit**).
2. `public.users` (FK `users_id_fkey` → `auth.users`).
3. Tablas sin dependencias cruzadas fuertes: `exercises`, `teacher_applications`, …
4. Dependientes: `routines` → `routine_exercises` / `routine_assignments` / `user_progress` / `planning_slots`.
5. Social/messaging/live: links → groups → conversations → messages, etc.
6. Storage: bucket `exercises-media` (ya existe en calistry) — copiar objetos si InsForge revive o desde backup local.

Ver `01_fk_import_order.md`.

## Passwords / Auth

- Los hashes de InsForge **no se migran**.
- Tras crear usuarios Auth: **reset password** / magic link / “olvidé contraseña”.
- Usuarios Google: re-login cuando se configure Google OAuth (**Fase final**, no ahora).

## Auth Admin API (pasos locales)

```powershell
# NO commitear estas vars
$env:SUPABASE_URL = "https://hgljsmvuckrqnaszwyck.supabase.co"
$env:SUPABASE_SERVICE_ROLE_KEY = "<service_role del Dashboard → Settings → API>"

node scripts/phase6_create_auth_users.mjs sql/migration_phase6/exports/users.json
```

`users.json` debe ser un array: `{ "id", "email", "email_confirmed"?, "user_metadata"? }`.

Sin `service_role`, MCP `execute_sql` puede insertar en `auth.users` como `postgres`, pero es frágil (identities, providers). Preferir Admin API.

## Storage

```powershell
# Requiere InsForge UP + claves locales
$env:INSFORGE_URL = "https://f7s8x5nh.eu-central.insforge.app"
$env:INSFORGE_API_KEY = "<ik_…>"
$env:SUPABASE_URL = "https://hgljsmvuckrqnaszwyck.supabase.co"
$env:SUPABASE_SERVICE_ROLE_KEY = "<service_role>"

node scripts/phase6_copy_storage.mjs
```

Si InsForge no responde: documentar pendiente; re-subir media manualmente o desde backup.

## Verificación post-import

Ejecutar `03_verify_counts.sql` en calistry (MCP o SQL editor).

## Siguiente

- **Fase 7:** cutover app/DNS/env a calistry.
- **Google OAuth:** al final.
- **InsForge:** no apagar / no DELETE (aún fuente de verdad si revive).
