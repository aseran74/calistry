# Estado migración / cutover (2026-12-13)

## Fase 6 — datos (actualizado tras backup InsForge)

Fuente: `backups latest` → `20261208_072022.sql.gz` (proyecto paused; restore cerrado).

| Destino | Filas | Notas |
|---------|------:|-------|
| `auth.users` | 4 | +2 migrados InsForge + 2 smoke previos calistry |
| `public.users` | 4 | +2 migrados (admin `alvaroserr@…`, `local.dev@…`) |
| `public.exercises` | 10 | seed demo repo (origen InsForge tenía 0) |
| resto `public.*` | 0 | origen dump vacío |
| `storage.objects` | 0 | origen vacío; bucket `exercises-media` OK |

UUIDs InsForge conservados — ver `INVENTORY.md`.

## Passwords / storage

- Passwords InsForge **no** migrados → recovery / magic link.
- Google user: re-login tras configurar OAuth.
- Media: nada que copiar (0 objects en dump).

## Fase 7 — cutover

Runtime apunta a Supabase Calistry (`ApiConfig` / Vercel dart-defines).  
Pendiente operativo: **Google OAuth** + smoke + release stores.
