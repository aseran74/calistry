-- Dry-run / inventario InsForge (solo lectura).
-- Ejecutar en InsForge cuando el backend responda:
--   npx -y @insforge/cli@0.2.8 db query "$(Get-Content -Raw sql/migration_phase6/00_inventory_insforge.sql)" --json

SELECT 'public.users' AS table_name, count(*)::bigint AS rows FROM public.users
UNION ALL SELECT 'public.exercises', count(*) FROM public.exercises
UNION ALL SELECT 'public.routines', count(*) FROM public.routines
UNION ALL SELECT 'public.routine_exercises', count(*) FROM public.routine_exercises
UNION ALL SELECT 'public.routine_assignments', count(*) FROM public.routine_assignments
UNION ALL SELECT 'public.user_progress', count(*) FROM public.user_progress
UNION ALL SELECT 'public.user_favorites', count(*) FROM public.user_favorites
UNION ALL SELECT 'public.exercise_submissions', count(*) FROM public.exercise_submissions
UNION ALL SELECT 'public.teacher_applications', count(*) FROM public.teacher_applications
UNION ALL SELECT 'public.teacher_student_links', count(*) FROM public.teacher_student_links
UNION ALL SELECT 'public.teacher_follows', count(*) FROM public.teacher_follows
UNION ALL SELECT 'public.teacher_likes', count(*) FROM public.teacher_likes
UNION ALL SELECT 'public.teacher_groups', count(*) FROM public.teacher_groups
UNION ALL SELECT 'public.teacher_group_members', count(*) FROM public.teacher_group_members
UNION ALL SELECT 'public.conversations', count(*) FROM public.conversations
UNION ALL SELECT 'public.conversation_participants', count(*) FROM public.conversation_participants
UNION ALL SELECT 'public.messages', count(*) FROM public.messages
UNION ALL SELECT 'public.group_conversations', count(*) FROM public.group_conversations
UNION ALL SELECT 'public.group_conversation_participants', count(*) FROM public.group_conversation_participants
UNION ALL SELECT 'public.group_messages', count(*) FROM public.group_messages
UNION ALL SELECT 'public.live_classes', count(*) FROM public.live_classes
UNION ALL SELECT 'public.live_class_participants', count(*) FROM public.live_class_participants
UNION ALL SELECT 'public.live_class_chat_messages', count(*) FROM public.live_class_chat_messages
UNION ALL SELECT 'public.admin_logs', count(*) FROM public.admin_logs
UNION ALL SELECT 'public.planning_slots', count(*) FROM public.planning_slots
ORDER BY 1;
