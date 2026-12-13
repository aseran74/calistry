# Estado Fase 6 (2026-12-13)

## `supabase_cursor (2).sql`

**Solo schema (DDL).** Sin `INSERT`/`COPY`. Ya cubierto por Fase 1 en calistry.

## Datos migrados a calistry

| Tabla | Filas | Origen |
|-------|------:|--------|
| `public.exercises` | 10 (seed demo) | `supabase/migrations/001` vía `02_seed_exercises_from_repo.sql` |
| resto `public.*` | 0 | — |
| `auth.users` | 0 | pendiente |

## Auth users

- **Creados:** 0
- **Pendientes:** todos los de InsForge (backend **503**, sin export UUID/email)
- Histórico conocido: `alvaroserr@gmail.com` era `admin` en InsForge (UUID no disponible en dumps locales)

## Passwords

No migrables. Tras import Auth: reset / magic link / olvidé contraseña. Google: re-login cuando se configure OAuth (final).

## Storage

Bucket `exercises-media` existe en calistry; **objetos no copiados** (InsForge 503). Script: `scripts/phase6_copy_storage.mjs`.

## Riesgos residuales

1. Sin dump de producción: pérdida de datos de negocio hasta que InsForge responda o haya backup.
2. Seed de 10 ejercicios **no** preserva UUIDs/media de prod.
3. `service_role` no está en MCP/env local → Auth Admin API pendiente de ejecución humana.
4. MCP InsForge no usable desde subagente (`needsAuth` / error).

## Desbloqueo

1. Dashboard InsForge: reactivar instancia `f7s8x5nh` si está suspended.
2. `npx @insforge/cli@0.2.8 login` + `scripts/phase6_export_insforge.ps1`
3. `SUPABASE_SERVICE_ROLE_KEY` local → `phase6_create_auth_users.mjs` → import `public_data.sql`
4. Copiar storage; verificar con `03_verify_counts.sql`
