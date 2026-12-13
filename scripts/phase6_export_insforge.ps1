# Export lectura InsForge → sql/migration_phase6/exports/
# NO borra nada. Requiere backend InsForge UP + CLI autenticada.
# Uso: pwsh scripts/phase6_export_insforge.ps1

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $root "sql\migration_phase6\exports"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

Write-Host "Inventario conteos..."
npx -y @insforge/cli@0.2.8 db query (Get-Content -Raw (Join-Path $root "sql\migration_phase6\00_inventory_insforge.sql")) --json |
  Out-File -Encoding utf8 (Join-Path $outDir "counts.json")

$tables = @(
  "users","exercises","routines","routine_exercises","routine_assignments",
  "user_progress","user_favorites","exercise_submissions","teacher_applications",
  "teacher_student_links","teacher_follows","teacher_likes","teacher_groups",
  "teacher_group_members","conversations","conversation_participants","messages",
  "group_conversations","group_conversation_participants","group_messages",
  "live_classes","live_class_participants","live_class_chat_messages","admin_logs","planning_slots"
)

Write-Host "Export SQL data (todas las tablas public listadas)..."
npx -y @insforge/cli@0.2.8 db export --format sql --tables ($tables -join ",") -o (Join-Path $outDir "public_data.sql")

Write-Host "Muestra users (sin passwords)..."
npx -y @insforge/cli@0.2.8 db query "SELECT id, email, username, role, nivel, is_active, created_at FROM public.users ORDER BY created_at NULLS LAST LIMIT 50" --json |
  Out-File -Encoding utf8 (Join-Path $outDir "users_sample.json")

Write-Host "Listado storage exercises-media (si existe)..."
npx -y @insforge/cli@0.2.8 storage list-objects exercises-media --json 2>$null |
  Out-File -Encoding utf8 (Join-Path $outDir "storage_exercises_media.json")

Write-Host "OK → $outDir"
Write-Host "Siguiente: node scripts/phase6_create_auth_users.mjs (con SERVICE_ROLE) y luego import public_data.sql"
