-- Dry-run / inventario InsForge (solo lectura).
-- Ejecutar: npx -y @insforge/cli@0.2.8 db query "$(Get-Content sql/migration_phase6/00_inventory_counts.sql -Raw)" --json

SELECT c.relname AS table_name, c.n_live_tup AS approx_rows
FROM pg_stat_user_tables c
WHERE schemaname = 'public'
ORDER BY c.relname;

-- Conteos exactos (más lento; preferir cuando el volumen sea bajo)
-- SELECT 'users' AS table_name, COUNT(*) FROM public.users
-- UNION ALL SELECT 'exercises', COUNT(*) FROM public.exercises
-- ... (usar scripts/phase6_export_insforge.ps1)

SELECT COUNT(*) AS auth_users FROM auth.users;

SELECT bucket_id, COUNT(*) AS objects
FROM storage.objects
GROUP BY bucket_id
ORDER BY 1;
