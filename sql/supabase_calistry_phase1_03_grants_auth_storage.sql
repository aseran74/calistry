-- Fase 1 calistry chunk
SET search_path = public, pg_catalog;
SET check_function_bodies = off;

-- =============================================================================
-- FK public.users -> auth.users
-- =============================================================================
ALTER TABLE ONLY public.users
  ADD CONSTRAINT users_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- =============================================================================
-- Trigger: nuevo usuario Auth -> perfil public.users (role default user)
-- =============================================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  INSERT INTO public.users (id, email, username, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.email, NEW.id::text || '@users.local'),
    COALESCE(NEW.raw_user_meta_data->>'username', NULL),
    'user'::public.role_enum
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.handle_new_user() TO service_role;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- =============================================================================
-- GRANTs minimos (tras REVOKE del dump) — RLS filtra filas
-- =============================================================================
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;

-- Helpers RLS: solo authenticated (anon no debe llamarlas por RPC).
GRANT EXECUTE ON FUNCTION public.can_access_conversation(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_access_group_conversation(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_access_live_class(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.current_app_role() TO authenticated;
GRANT EXECUTE ON FUNCTION public.has_approved_teacher_student_link(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.has_teacher_student_link(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_teacher_user(uuid) TO authenticated;
-- Lectura publica intencional (ranking/stats profesores).
GRANT EXECUTE ON FUNCTION public.get_teacher_social_stats(uuid) TO authenticated, anon;
GRANT EXECUTE ON FUNCTION public.get_top_teachers(integer) TO authenticated, anon;

-- =============================================================================
-- Parche: planning_slots (+ RLS + grants)
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.planning_slots (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  day_of_week smallint NOT NULL CHECK (day_of_week >= 1 AND day_of_week <= 7),
  hour smallint NOT NULL CHECK (hour >= 0 AND hour <= 23),
  minute smallint NOT NULL DEFAULT 0 CHECK (minute >= 0 AND minute <= 59),
  routine_id uuid NOT NULL REFERENCES public.routines(id) ON DELETE CASCADE,
  routine_name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_planning_slots_user_id
  ON public.planning_slots(user_id);

CREATE INDEX IF NOT EXISTS idx_planning_slots_user_day_hour
  ON public.planning_slots(user_id, day_of_week, hour, minute);

ALTER TABLE public.planning_slots ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS planning_slots_select_own ON public.planning_slots;
CREATE POLICY planning_slots_select_own
  ON public.planning_slots FOR SELECT
  USING (user_id = auth.uid());

DROP POLICY IF EXISTS planning_slots_insert_own ON public.planning_slots;
CREATE POLICY planning_slots_insert_own
  ON public.planning_slots FOR INSERT
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS planning_slots_delete_own ON public.planning_slots;
CREATE POLICY planning_slots_delete_own
  ON public.planning_slots FOR DELETE
  USING (user_id = auth.uid());

REVOKE ALL ON TABLE public.planning_slots FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON public.planning_slots TO authenticated;
GRANT ALL ON public.planning_slots TO service_role;

-- =============================================================================
-- Parche: schedule columns en routine_assignments
-- =============================================================================
ALTER TABLE public.routine_assignments
  ADD COLUMN IF NOT EXISTS schedule_days smallint[] NULL,
  ADD COLUMN IF NOT EXISTS schedule_hour smallint NULL,
  ADD COLUMN IF NOT EXISTS schedule_minute smallint NOT NULL DEFAULT 0;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'routine_assignments_schedule_hour_ck'
  ) THEN
    ALTER TABLE public.routine_assignments
      ADD CONSTRAINT routine_assignments_schedule_hour_ck
      CHECK (schedule_hour IS NULL OR (schedule_hour >= 0 AND schedule_hour <= 23));
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'routine_assignments_schedule_minute_ck'
  ) THEN
    ALTER TABLE public.routine_assignments
      ADD CONSTRAINT routine_assignments_schedule_minute_ck
      CHECK (schedule_minute >= 0 AND schedule_minute <= 59);
  END IF;
END $$;

COMMENT ON COLUMN public.routine_assignments.schedule_days IS 'Dias 1=lun..7=dom; NULL o vacio = sin dias fijos';
COMMENT ON COLUMN public.routine_assignments.schedule_hour IS 'Hora local sugerida (0-23); NULL si no se indica hora';
COMMENT ON COLUMN public.routine_assignments.schedule_minute IS 'Minutos (0-59), con schedule_hour';

-- =============================================================================
-- Storage: bucket exercises-media + policies
-- =============================================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'exercises-media',
  'exercises-media',
  true,
  104857600,
  ARRAY['video/mp4','video/webm','image/gif','image/jpeg','image/png','image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- storage.objects ya tiene RLS en proyectos Supabase; no ALTER (requiere owner).

DROP POLICY IF EXISTS exercises_media_select_authenticated ON storage.objects;
CREATE POLICY exercises_media_select_authenticated
  ON storage.objects FOR SELECT TO authenticated, anon
  USING (bucket_id = 'exercises-media');

DROP POLICY IF EXISTS exercises_media_insert_authenticated ON storage.objects;
CREATE POLICY exercises_media_insert_authenticated
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'exercises-media');

DROP POLICY IF EXISTS exercises_media_update_authenticated ON storage.objects;
CREATE POLICY exercises_media_update_authenticated
  ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'exercises-media')
  WITH CHECK (bucket_id = 'exercises-media');

DROP POLICY IF EXISTS exercises_media_delete_authenticated ON storage.objects;
CREATE POLICY exercises_media_delete_authenticated
  ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'exercises-media');

