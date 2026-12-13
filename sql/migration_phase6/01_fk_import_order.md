# Orden de import FK-safe (calistry)

`public.users.id` → `REFERENCES auth.users(id) ON DELETE CASCADE`.

## 0. Auth

1. `auth.users` (+ identities vía Admin API preferible)

## 1. Perfiles

2. `public.users`

## 2. Catálogo / ownership

3. `public.exercises` (`owner_user_id` → users, nullable)
4. `public.exercise_submissions` (users; `published_exercise_id` → exercises nullable)

## 3. Rutinas y progreso

5. `public.routines`
6. `public.routine_exercises`
7. `public.routine_assignments`
8. `public.user_progress`
9. `public.user_favorites`
10. `public.planning_slots` (si existe en origen)

## 4. Profesores / social

11. `public.teacher_applications`
12. `public.teacher_student_links`
13. `public.teacher_follows`
14. `public.teacher_likes`
15. `public.teacher_groups`
16. `public.teacher_group_members`

## 5. Mensajería 1:1

17. `public.conversations`
18. `public.conversation_participants`
19. `public.messages`

## 6. Grupos chat

20. `public.group_conversations`
21. `public.group_conversation_participants`
22. `public.group_messages`

## 7. Clases en vivo

23. `public.live_classes`
24. `public.live_class_participants`
25. `public.live_class_chat_messages`

## 8. Admin

26. `public.admin_logs`

## 9. Storage objects

Fuera de SQL: copiar bucket `exercises-media` (paths en `video_url` / `gif_url` / `thumbnail_url`).
