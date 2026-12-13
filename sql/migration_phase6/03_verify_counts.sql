-- Verificación post-import en calistry (lectura).

SELECT 'auth.users' AS table_name, count(*)::bigint AS rows FROM auth.users
UNION ALL SELECT 'public.users', count(*) FROM public.users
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
UNION ALL SELECT 'storage.objects(exercises-media)', count(*) FROM storage.objects WHERE bucket_id = 'exercises-media'
ORDER BY 1;

-- Orfandad: perfiles sin auth (debe ser 0)
SELECT count(*)::int AS public_users_missing_auth
FROM public.users u
LEFT JOIN auth.users a ON a.id = u.id
WHERE a.id IS NULL;
