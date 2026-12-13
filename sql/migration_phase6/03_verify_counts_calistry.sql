-- Ejecutar en calistry (MCP execute_sql) tras el import.
SELECT 'auth.users' AS table_name, COUNT(*)::bigint AS row_count FROM auth.users
UNION ALL SELECT 'public.users', COUNT(*) FROM public.users
UNION ALL SELECT 'exercises', COUNT(*) FROM public.exercises
UNION ALL SELECT 'routines', COUNT(*) FROM public.routines
UNION ALL SELECT 'routine_exercises', COUNT(*) FROM public.routine_exercises
UNION ALL SELECT 'teacher_applications', COUNT(*) FROM public.teacher_applications
UNION ALL SELECT 'teacher_follows', COUNT(*) FROM public.teacher_follows
UNION ALL SELECT 'teacher_likes', COUNT(*) FROM public.teacher_likes
UNION ALL SELECT 'teacher_groups', COUNT(*) FROM public.teacher_groups
UNION ALL SELECT 'teacher_group_members', COUNT(*) FROM public.teacher_group_members
UNION ALL SELECT 'teacher_student_links', COUNT(*) FROM public.teacher_student_links
UNION ALL SELECT 'conversations', COUNT(*) FROM public.conversations
UNION ALL SELECT 'conversation_participants', COUNT(*) FROM public.conversation_participants
UNION ALL SELECT 'messages', COUNT(*) FROM public.messages
UNION ALL SELECT 'group_conversations', COUNT(*) FROM public.group_conversations
UNION ALL SELECT 'group_conversation_participants', COUNT(*) FROM public.group_conversation_participants
UNION ALL SELECT 'group_messages', COUNT(*) FROM public.group_messages
UNION ALL SELECT 'live_classes', COUNT(*) FROM public.live_classes
UNION ALL SELECT 'live_class_participants', COUNT(*) FROM public.live_class_participants
UNION ALL SELECT 'live_class_chat_messages', COUNT(*) FROM public.live_class_chat_messages
UNION ALL SELECT 'routine_assignments', COUNT(*) FROM public.routine_assignments
UNION ALL SELECT 'exercise_submissions', COUNT(*) FROM public.exercise_submissions
UNION ALL SELECT 'user_favorites', COUNT(*) FROM public.user_favorites
UNION ALL SELECT 'user_progress', COUNT(*) FROM public.user_progress
UNION ALL SELECT 'planning_slots', COUNT(*) FROM public.planning_slots
UNION ALL SELECT 'admin_logs', COUNT(*) FROM public.admin_logs
ORDER BY 1;

-- Orfandad: public.users sin auth
SELECT u.id, u.email
FROM public.users u
LEFT JOIN auth.users a ON a.id = u.id
WHERE a.id IS NULL;

-- Storage
SELECT bucket_id, COUNT(*) AS objects
FROM storage.objects
WHERE bucket_id = 'exercises-media'
GROUP BY 1;
