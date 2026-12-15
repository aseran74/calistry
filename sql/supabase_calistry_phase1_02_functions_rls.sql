-- Fase 1 calistry chunk
SET search_path = public, pg_catalog;
SET check_function_bodies = off;

CREATE FUNCTION public.can_access_conversation(target_conversation_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists(
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = target_conversation_id
      and cp.user_id = auth.uid()
  );
$$;

REVOKE ALL ON FUNCTION public.can_access_conversation(target_conversation_id uuid) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.can_access_group_conversation(target_group_conversation_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists(
    select 1
    from public.group_conversation_participants gp
    where gp.group_conversation_id = target_group_conversation_id
      and gp.user_id = auth.uid()
  );
$$;

REVOKE ALL ON FUNCTION public.can_access_group_conversation(target_group_conversation_id uuid) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.can_access_live_class(target_live_class_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists(
    select 1
    from public.live_classes lc
    where lc.id = target_live_class_id
      and (
        lc.teacher_user_id = auth.uid()
        or exists (
          select 1
          from public.teacher_student_links l
          where l.teacher_user_id = lc.teacher_user_id
            and l.student_user_id = auth.uid()
            and l.status = 'approved'
        )
      )
  );
$$;

REVOKE ALL ON FUNCTION public.can_access_live_class(target_live_class_id uuid) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.current_app_role() RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select u.role::text from public.users u where u.id = auth.uid()), 'user');
$$;

REVOKE ALL ON FUNCTION public.current_app_role() FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.get_teacher_social_stats(p_teacher_user_id uuid) RETURNS TABLE(teacher_user_id uuid, followers_count bigint, likes_count bigint, liked_by_me boolean, followed_by_me boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT
    p_teacher_user_id AS teacher_user_id,
    (SELECT count(*)::bigint FROM public.teacher_follows tf WHERE tf.teacher_user_id = p_teacher_user_id) AS followers_count,
    (SELECT count(*)::bigint FROM public.teacher_likes tl WHERE tl.teacher_user_id = p_teacher_user_id) AS likes_count,
    EXISTS (SELECT 1 FROM public.teacher_likes tl WHERE tl.teacher_user_id = p_teacher_user_id AND tl.user_id = auth.uid()) AS liked_by_me,
    EXISTS (SELECT 1 FROM public.teacher_follows tf WHERE tf.teacher_user_id = p_teacher_user_id AND tf.user_id = auth.uid()) AS followed_by_me;
$$;

REVOKE ALL ON FUNCTION public.get_teacher_social_stats(p_teacher_user_id uuid) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.get_top_teachers(p_limit integer DEFAULT 10) RETURNS TABLE(teacher_user_id uuid, display_name text, specialty text, bio text, followers_count bigint, likes_count bigint, liked_by_me boolean, followed_by_me boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  WITH ranked AS (
    SELECT
      ta.user_id,
      ta.display_name,
      ta.specialty,
      ta.bio,
      COALESCE(f.cnt, 0)::bigint AS followers_count,
      COALESCE(l.cnt, 0)::bigint AS likes_count
    FROM public.teacher_applications ta
    LEFT JOIN (
      SELECT tf.teacher_user_id, count(*)::bigint AS cnt
      FROM public.teacher_follows tf
      GROUP BY tf.teacher_user_id
    ) f ON f.teacher_user_id = ta.user_id
    LEFT JOIN (
      SELECT tl.teacher_user_id, count(*)::bigint AS cnt
      FROM public.teacher_likes tl
      GROUP BY tl.teacher_user_id
    ) l ON l.teacher_user_id = ta.user_id
    WHERE ta.status = 'approved'
  )
  SELECT
    r.user_id AS teacher_user_id,
    r.display_name,
    r.specialty,
    r.bio,
    r.followers_count,
    r.likes_count,
    EXISTS (
      SELECT 1 FROM public.teacher_likes tl
      WHERE tl.teacher_user_id = r.user_id AND tl.user_id = auth.uid()
    ) AS liked_by_me,
    EXISTS (
      SELECT 1 FROM public.teacher_follows tf
      WHERE tf.teacher_user_id = r.user_id AND tf.user_id = auth.uid()
    ) AS followed_by_me
  FROM ranked r
  ORDER BY r.followers_count DESC, r.likes_count DESC, r.display_name ASC
  LIMIT GREATEST(1, LEAST(COALESCE(p_limit, 10), 50));
$$;

REVOKE ALL ON FUNCTION public.get_top_teachers(p_limit integer) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.has_approved_teacher_student_link(user_a uuid, user_b uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists(
    select 1
    from public.teacher_student_links l
    where l.status = 'approved'
      and (
        (l.teacher_user_id = user_a and l.student_user_id = user_b) or
        (l.teacher_user_id = user_b and l.student_user_id = user_a)
      )
  );
$$;

REVOKE ALL ON FUNCTION public.has_approved_teacher_student_link(user_a uuid, user_b uuid) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.has_teacher_student_link(user_a uuid, user_b uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists(
    select 1
    from public.teacher_student_links l
    where
      (l.teacher_user_id = user_a and l.student_user_id = user_b) or
      (l.teacher_user_id = user_b and l.student_user_id = user_a)
  );
$$;

REVOKE ALL ON FUNCTION public.has_teacher_student_link(user_a uuid, user_b uuid) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.is_teacher_user(target_user_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists(
    select 1
    from public.users u
    where u.id = target_user_id
      and u.role = 'teacher'
  );
$$;

REVOKE ALL ON FUNCTION public.is_teacher_user(target_user_id uuid) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.users_protect_role() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  -- SQL directo sin JWT, o admin del proyecto vía MCP/panel
  IF auth.jwt() IS NULL OR auth.jwt()->>'role' = 'service_role' THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    NEW.role := 'user';
  ELSIF NEW.role IS DISTINCT FROM OLD.role AND public.current_app_role() IS DISTINCT FROM 'admin' THEN
    NEW.role := OLD.role;
  END IF;
  RETURN NEW;
END $$;

REVOKE ALL ON FUNCTION public.users_protect_role() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_users_protect_role BEFORE INSERT OR UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.users_protect_role();

ALTER TABLE public.admin_logs ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.conversation_participants ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.exercise_submissions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.exercises ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.group_conversation_participants ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.group_conversations ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.group_messages ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.live_class_chat_messages ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.live_class_participants ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.live_classes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.routine_assignments ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.routine_exercises ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.routines ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.teacher_applications ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.teacher_follows ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.teacher_group_members ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.teacher_groups ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.teacher_likes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.teacher_student_links ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.user_favorites ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.user_progress ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

CREATE POLICY admin_logs_insert ON public.admin_logs FOR INSERT WITH CHECK ((admin_id = auth.uid()));

CREATE POLICY conversation_participants_insert_related ON public.conversation_participants FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_participants.conversation_id) AND ((c.teacher_user_id = auth.uid()) OR (c.student_user_id = auth.uid()))))));

CREATE POLICY conversation_participants_select_related ON public.conversation_participants FOR SELECT USING (((user_id = auth.uid()) OR public.can_access_conversation(conversation_id)));

CREATE POLICY conversations_insert_related ON public.conversations FOR INSERT WITH CHECK ((((teacher_user_id = auth.uid()) OR (student_user_id = auth.uid())) AND public.has_approved_teacher_student_link(teacher_user_id, student_user_id)));

CREATE POLICY conversations_select_related ON public.conversations FOR SELECT USING (((teacher_user_id = auth.uid()) OR (student_user_id = auth.uid())));

CREATE POLICY exercise_submissions_admin_all ON public.exercise_submissions USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY exercise_submissions_delete_own_pending ON public.exercise_submissions FOR DELETE USING (((proposed_by_user_id = auth.uid()) AND (status = 'pending'::text)));

CREATE POLICY exercise_submissions_insert_own ON public.exercise_submissions FOR INSERT WITH CHECK ((proposed_by_user_id = auth.uid()));

CREATE POLICY exercise_submissions_select_own ON public.exercise_submissions FOR SELECT USING ((proposed_by_user_id = auth.uid()));

CREATE POLICY exercise_submissions_update_own_pending ON public.exercise_submissions FOR UPDATE USING (((proposed_by_user_id = auth.uid()) AND (status = 'pending'::text))) WITH CHECK (((proposed_by_user_id = auth.uid()) AND (status = 'pending'::text)));

CREATE POLICY exercises_all_admin ON public.exercises USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY exercises_select ON public.exercises FOR SELECT USING ((is_active = true));

CREATE POLICY exercises_select_owner ON public.exercises FOR SELECT USING ((owner_user_id = auth.uid()));

CREATE POLICY exercises_teacher_delete_own ON public.exercises FOR DELETE USING ((owner_user_id = auth.uid()));

CREATE POLICY exercises_teacher_insert ON public.exercises FOR INSERT WITH CHECK (((public.current_app_role() = 'teacher'::text) AND (owner_user_id = auth.uid())));

CREATE POLICY exercises_teacher_update_own ON public.exercises FOR UPDATE USING ((owner_user_id = auth.uid())) WITH CHECK ((owner_user_id = auth.uid()));

CREATE POLICY group_conversation_participants_insert_teacher ON public.group_conversation_participants FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.group_conversations gc
     JOIN public.teacher_groups g ON ((g.id = gc.group_id)))
  WHERE ((gc.id = group_conversation_participants.group_conversation_id) AND (g.teacher_user_id = auth.uid())))));

CREATE POLICY group_conversation_participants_select_related ON public.group_conversation_participants FOR SELECT USING (((user_id = auth.uid()) OR public.can_access_group_conversation(group_conversation_id)));

CREATE POLICY group_conversations_insert_teacher ON public.group_conversations FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.teacher_groups g
  WHERE ((g.id = group_conversations.group_id) AND (g.teacher_user_id = auth.uid())))));

CREATE POLICY group_conversations_select_related ON public.group_conversations FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.teacher_groups g
     JOIN public.teacher_group_members m ON ((m.group_id = g.id)))
  WHERE ((g.id = group_conversations.group_id) AND ((g.teacher_user_id = auth.uid()) OR (m.student_user_id = auth.uid()))))));

CREATE POLICY group_messages_insert_sender ON public.group_messages FOR INSERT WITH CHECK (((sender_user_id = auth.uid()) AND public.can_access_group_conversation(group_conversation_id)));

CREATE POLICY group_messages_select_related ON public.group_messages FOR SELECT USING (public.can_access_group_conversation(group_conversation_id));

CREATE POLICY live_class_chat_messages_insert_accessible ON public.live_class_chat_messages FOR INSERT WITH CHECK (((sender_user_id = auth.uid()) AND public.can_access_live_class(live_class_id)));

CREATE POLICY live_class_chat_messages_select_accessible ON public.live_class_chat_messages FOR SELECT USING (public.can_access_live_class(live_class_id));

CREATE POLICY live_class_participants_insert_accessible ON public.live_class_participants FOR INSERT WITH CHECK (((user_id = auth.uid()) AND public.can_access_live_class(live_class_id)));

CREATE POLICY live_class_participants_select_accessible ON public.live_class_participants FOR SELECT USING (public.can_access_live_class(live_class_id));

CREATE POLICY live_class_participants_update_self ON public.live_class_participants FOR UPDATE USING (((user_id = auth.uid()) OR public.can_access_live_class(live_class_id))) WITH CHECK (((user_id = auth.uid()) OR public.can_access_live_class(live_class_id)));

CREATE POLICY live_classes_insert_teacher ON public.live_classes FOR INSERT WITH CHECK (((teacher_user_id = auth.uid()) AND (public.current_app_role() = 'teacher'::text)));

CREATE POLICY live_classes_select_accessible ON public.live_classes FOR SELECT USING (((teacher_user_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM public.teacher_student_links l
  WHERE ((l.teacher_user_id = live_classes.teacher_user_id) AND (l.student_user_id = auth.uid()) AND (l.status = 'approved'::text))))));

CREATE POLICY live_classes_update_teacher ON public.live_classes FOR UPDATE USING ((teacher_user_id = auth.uid())) WITH CHECK ((teacher_user_id = auth.uid()));

CREATE POLICY messages_insert_sender ON public.messages FOR INSERT WITH CHECK (((sender_user_id = auth.uid()) AND public.can_access_conversation(conversation_id)));

CREATE POLICY messages_select_related ON public.messages FOR SELECT USING (public.can_access_conversation(conversation_id));

CREATE POLICY routine_assignments_delete_teacher ON public.routine_assignments FOR DELETE USING ((teacher_user_id = auth.uid()));

CREATE POLICY routine_assignments_insert_teacher ON public.routine_assignments FOR INSERT WITH CHECK (((teacher_user_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM public.routines r
  WHERE ((r.id = routine_assignments.routine_id) AND (r.user_id = auth.uid())))) AND (EXISTS ( SELECT 1
   FROM public.teacher_student_links l
  WHERE ((l.teacher_user_id = auth.uid()) AND (l.student_user_id = routine_assignments.student_user_id) AND (l.status = 'approved'::text))))));

CREATE POLICY routine_assignments_select_related ON public.routine_assignments FOR SELECT USING (((teacher_user_id = auth.uid()) OR (student_user_id = auth.uid()) OR (public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))));

CREATE POLICY routine_assignments_update_teacher ON public.routine_assignments FOR UPDATE USING ((teacher_user_id = auth.uid())) WITH CHECK ((teacher_user_id = auth.uid()));

CREATE POLICY routine_exercises_admin_all ON public.routine_exercises USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY routine_exercises_delete ON public.routine_exercises FOR DELETE USING ((EXISTS ( SELECT 1
   FROM public.routines r
  WHERE ((r.id = routine_exercises.routine_id) AND (r.user_id = auth.uid())))));

CREATE POLICY routine_exercises_insert ON public.routine_exercises FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.routines r
  WHERE ((r.id = routine_exercises.routine_id) AND (r.user_id = auth.uid())))));

CREATE POLICY routine_exercises_select ON public.routine_exercises FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.routines r
  WHERE ((r.id = routine_exercises.routine_id) AND ((r.user_id = auth.uid()) OR (r.is_public = true))))));

CREATE POLICY routine_exercises_select_assigned_student ON public.routine_exercises FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.routine_assignments ra
  WHERE ((ra.routine_id = routine_exercises.routine_id) AND (ra.student_user_id = auth.uid())))));

CREATE POLICY routine_exercises_update ON public.routine_exercises FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.routines r
  WHERE ((r.id = routine_exercises.routine_id) AND (r.user_id = auth.uid())))));

CREATE POLICY routines_admin_all ON public.routines USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY routines_delete_own ON public.routines FOR DELETE USING ((user_id = auth.uid()));

CREATE POLICY routines_insert ON public.routines FOR INSERT WITH CHECK ((user_id = auth.uid()));

CREATE POLICY routines_select_assigned_student ON public.routines FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.routine_assignments ra
  WHERE ((ra.routine_id = routines.id) AND (ra.student_user_id = auth.uid())))));

CREATE POLICY routines_select_own ON public.routines FOR SELECT USING ((user_id = auth.uid()));

CREATE POLICY routines_select_public ON public.routines FOR SELECT USING ((is_public = true));

CREATE POLICY routines_update_own ON public.routines FOR UPDATE USING ((user_id = auth.uid()));

CREATE POLICY teacher_applications_admin_all ON public.teacher_applications USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY teacher_applications_insert_own ON public.teacher_applications FOR INSERT WITH CHECK (((user_id = auth.uid()) AND (public.current_app_role() = 'user'::text)));

CREATE POLICY teacher_applications_select_approved ON public.teacher_applications FOR SELECT USING ((status = 'approved'::text));

CREATE POLICY teacher_applications_select_own ON public.teacher_applications FOR SELECT USING ((user_id = auth.uid()));

CREATE POLICY teacher_applications_update_own_approved ON public.teacher_applications FOR UPDATE USING (((user_id = auth.uid()) AND (status = 'approved'::text) AND (public.current_app_role() = 'teacher'::text))) WITH CHECK (((user_id = auth.uid()) AND (status = 'approved'::text) AND (public.current_app_role() = 'teacher'::text)));

CREATE POLICY teacher_applications_update_own_pending ON public.teacher_applications FOR UPDATE USING (((user_id = auth.uid()) AND (status = ANY (ARRAY['pending'::text, 'rejected'::text])))) WITH CHECK (((user_id = auth.uid()) AND (status = ANY (ARRAY['pending'::text, 'rejected'::text]))));

CREATE POLICY teacher_follows_admin_all ON public.teacher_follows USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY teacher_follows_delete_own ON public.teacher_follows FOR DELETE USING (((user_id = auth.uid()) AND (public.current_app_role() = 'user'::text)));

CREATE POLICY teacher_follows_insert_student ON public.teacher_follows FOR INSERT WITH CHECK (((user_id = auth.uid()) AND (public.current_app_role() = 'user'::text) AND (user_id <> teacher_user_id) AND public.is_teacher_user(teacher_user_id)));

CREATE POLICY teacher_follows_select ON public.teacher_follows FOR SELECT USING (true);

CREATE POLICY teacher_group_members_delete_teacher ON public.teacher_group_members FOR DELETE USING ((EXISTS ( SELECT 1
   FROM public.teacher_groups g
  WHERE ((g.id = teacher_group_members.group_id) AND (g.teacher_user_id = auth.uid())))));

CREATE POLICY teacher_group_members_insert_teacher ON public.teacher_group_members FOR INSERT WITH CHECK (((EXISTS ( SELECT 1
   FROM public.teacher_groups g
  WHERE ((g.id = teacher_group_members.group_id) AND (g.teacher_user_id = auth.uid())))) AND (EXISTS ( SELECT 1
   FROM public.teacher_student_links l
  WHERE ((l.teacher_user_id = auth.uid()) AND (l.student_user_id = teacher_group_members.student_user_id) AND (l.status = 'approved'::text))))));

CREATE POLICY teacher_group_members_select_related ON public.teacher_group_members FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.teacher_groups g
  WHERE ((g.id = teacher_group_members.group_id) AND ((g.teacher_user_id = auth.uid()) OR (teacher_group_members.student_user_id = auth.uid()))))));

CREATE POLICY teacher_groups_delete_owner ON public.teacher_groups FOR DELETE USING ((teacher_user_id = auth.uid()));

CREATE POLICY teacher_groups_insert_owner ON public.teacher_groups FOR INSERT WITH CHECK (((teacher_user_id = auth.uid()) AND (public.current_app_role() = 'teacher'::text)));

CREATE POLICY teacher_groups_select_owner ON public.teacher_groups FOR SELECT USING ((teacher_user_id = auth.uid()));

CREATE POLICY teacher_groups_update_owner ON public.teacher_groups FOR UPDATE USING ((teacher_user_id = auth.uid())) WITH CHECK ((teacher_user_id = auth.uid()));

CREATE POLICY teacher_likes_admin_all ON public.teacher_likes USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY teacher_likes_delete_own ON public.teacher_likes FOR DELETE USING (((user_id = auth.uid()) AND (public.current_app_role() = 'user'::text)));

CREATE POLICY teacher_likes_insert_student ON public.teacher_likes FOR INSERT WITH CHECK (((user_id = auth.uid()) AND (public.current_app_role() = 'user'::text) AND (user_id <> teacher_user_id) AND public.is_teacher_user(teacher_user_id)));

CREATE POLICY teacher_likes_select ON public.teacher_likes FOR SELECT USING (true);

CREATE POLICY teacher_student_links_admin_all ON public.teacher_student_links USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY teacher_student_links_delete_pending_student ON public.teacher_student_links FOR DELETE USING (((student_user_id = auth.uid()) AND (status = 'pending'::text)));

CREATE POLICY teacher_student_links_insert_student ON public.teacher_student_links FOR INSERT WITH CHECK (((student_user_id = auth.uid()) AND (requested_by_user_id = auth.uid()) AND (teacher_user_id <> auth.uid()) AND public.is_teacher_user(teacher_user_id)));

CREATE POLICY teacher_student_links_select_related ON public.teacher_student_links FOR SELECT USING (((teacher_user_id = auth.uid()) OR (student_user_id = auth.uid())));

CREATE POLICY teacher_student_links_update_teacher ON public.teacher_student_links FOR UPDATE USING (((teacher_user_id = auth.uid()) AND (status = 'pending'::text))) WITH CHECK (((teacher_user_id = auth.uid()) AND (status = ANY (ARRAY['approved'::text, 'rejected'::text]))));

CREATE POLICY teacher_student_links_update_teacher_approved ON public.teacher_student_links FOR UPDATE USING (((teacher_user_id = auth.uid()) AND (status = 'approved'::text))) WITH CHECK (((teacher_user_id = auth.uid()) AND (status = 'approved'::text)));

CREATE POLICY user_favorites_admin_all ON public.user_favorites USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY user_favorites_own ON public.user_favorites USING ((user_id = auth.uid()));

CREATE POLICY user_progress_admin_all ON public.user_progress USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY user_progress_own ON public.user_progress USING ((user_id = auth.uid()));

CREATE POLICY users_insert ON public.users FOR INSERT TO authenticated WITH CHECK (id = auth.uid());

CREATE POLICY users_select_admin ON public.users FOR SELECT USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY users_select_own ON public.users FOR SELECT USING ((id = auth.uid()));

CREATE POLICY users_select_teacher_links ON public.users FOR SELECT USING (public.has_teacher_student_link(id, auth.uid()));

CREATE POLICY users_select_teacher_profiles ON public.users FOR SELECT USING ((role = 'teacher'::public.role_enum));

CREATE POLICY users_update_admin ON public.users FOR UPDATE USING ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text]))) WITH CHECK ((public.current_app_role() = ANY (ARRAY['admin'::text, 'moderator'::text])));

CREATE POLICY users_update_own ON public.users FOR UPDATE USING ((id = auth.uid()));

