# Inventario Fase 6 (fuente: backup InsForge)

Fuente: `backups latest` → `20261208_072022.sql.gz` (paused_at 2026-12-08).  
InsForge **no se puede restore** (`RESTORE_DISABLED` / wind-down); el OSS sigue en `paused`.

## Conteos InsForge (dump)

| Tabla | Filas |
|-------|------:|
| auth.users | 3 |
| public.users | 2 |
| public.* (resto) | 0 |
| storage.objects | 0 |
| storage.buckets | 1 (`exercises-media`) |

### auth.users (resumen)

| Email | UUID | Notas |
|-------|------|-------|
| alvaroserr@gmail.com | `944e70c8-87db-4ce0-b5e6-9d5548268777` | Google (password null); admin en public |
| local.dev@calistry.test | `92095a4c-f486-449f-8c42-993a2003a8ad` | email/password local |
| protect_role_test_49195@example.com | `c7d6813d-6056-4fe9-906d-d69ddbb3c60a` | solo auth, **sin** fila public → no migrado |

## Import calistry (ejecutado)

| Destino | Resultado |
|---------|-----------|
| auth.users + identities | Creados los 2 UUIDs de negocio (mismos IDs) |
| public.users | 2 filas upsert (admin + local.dev) |
| Otras tablas public | N/A (0 en origen) |
| Storage media | Pendiente / vacío en origen |

También había ya en calistry usuarios de smoke previos (`admin@calistry.app`, `demo@calistry.app`) — no tocados.

## Passwords

Hashes InsForge **no** se reutilizan en GoTrue. Tras import:

1. Dashboard → Authentication → usuario → *Send password recovery*, o
2. App “Olvidé contraseña” (SMTP calistry).
3. `alvaroserr@gmail.com`: re-login Google cuando se configure OAuth (Fase 7 / final).
