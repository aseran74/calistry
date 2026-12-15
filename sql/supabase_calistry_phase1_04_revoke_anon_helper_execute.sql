-- Fase 1 calistry: estrechar EXECUTE de helpers RLS para anon.
-- Aplicada como migration phase1_04_revoke_anon_helper_execute.

REVOKE EXECUTE ON FUNCTION public.can_access_conversation(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.can_access_group_conversation(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.can_access_live_class(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.current_app_role() FROM anon;
REVOKE EXECUTE ON FUNCTION public.has_approved_teacher_student_link(uuid, uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.has_teacher_student_link(uuid, uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.is_teacher_user(uuid) FROM anon;

GRANT EXECUTE ON FUNCTION public.can_access_conversation(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_access_group_conversation(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_access_live_class(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.current_app_role() TO authenticated;
GRANT EXECUTE ON FUNCTION public.has_approved_teacher_student_link(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.has_teacher_student_link(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_teacher_user(uuid) TO authenticated;
