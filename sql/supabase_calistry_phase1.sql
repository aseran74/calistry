-- Fase 1 calistry: schema adaptado desde sql/supabase_cursor (2).sql
-- Proyecto: hgljsmvuckrqnaszwyck (calistry)
-- Incluye: dump + GRANTs + auth FK/trigger + planning_slots + schedule + storage
-- No incluye datos de InsForge.

SET search_path = public, pg_catalog;
SET check_function_bodies = off;

CREATE TYPE public.category_enum AS ENUM (
    'fuerza',
    'movilidad',
    'cardio',
    'flexibilidad',
    'taichi',
    'calistenia',
    'tercera_edad'
);

CREATE TYPE public.difficulty_enum AS ENUM (
    'principiante',
    'intermedio',
    'avanzado',
    'facil',
    'moderado',
    'dificil'
);

CREATE TYPE public.nivel_enum AS ENUM (
    'principiante',
    'intermedio',
    'avanzado'
);

CREATE TYPE public.role_enum AS ENUM (
    'user',
    'admin',
    'moderator',
    'teacher'
);

CREATE TABLE public.admin_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid NOT NULL,
    action text NOT NULL,
    target_type text,
    target_id text,
    details jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.admin_logs FROM PUBLIC, anon, authenticated;

CREATE TABLE public.conversation_participants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    user_id uuid NOT NULL,
    participant_role text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT conversation_participants_participant_role_check CHECK ((participant_role = ANY (ARRAY['teacher'::text, 'student'::text])))
);

REVOKE ALL ON TABLE public.conversation_participants FROM PUBLIC, anon, authenticated;

CREATE TABLE public.conversations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    teacher_user_id uuid NOT NULL,
    student_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.conversations FROM PUBLIC, anon, authenticated;

CREATE TABLE public.exercise_submissions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    proposed_by_user_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    category public.category_enum NOT NULL,
    difficulty public.difficulty_enum NOT NULL,
    muscle_groups text[] DEFAULT '{}'::text[],
    video_url text,
    gif_url text,
    thumbnail_url text,
    duration_seconds integer,
    status text DEFAULT 'pending'::text NOT NULL,
    review_notes text,
    reviewed_by_user_id uuid,
    reviewed_at timestamp with time zone,
    published_exercise_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    reps integer,
    sets integer,
    CONSTRAINT exercise_submissions_reps_nonnegative CHECK (((reps IS NULL) OR (reps >= 0))),
    CONSTRAINT exercise_submissions_sets_nonnegative CHECK (((sets IS NULL) OR (sets >= 0))),
    CONSTRAINT exercise_submissions_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])))
);

REVOKE ALL ON TABLE public.exercise_submissions FROM PUBLIC, anon, authenticated;

CREATE TABLE public.exercises (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    description text,
    category public.category_enum NOT NULL,
    difficulty public.difficulty_enum NOT NULL,
    muscle_groups text[] DEFAULT '{}'::text[],
    video_url text,
    gif_url text,
    thumbnail_url text,
    duration_seconds integer,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    owner_user_id uuid,
    reps integer,
    sets integer,
    CONSTRAINT exercises_reps_nonnegative CHECK (((reps IS NULL) OR (reps >= 0))),
    CONSTRAINT exercises_sets_nonnegative CHECK (((sets IS NULL) OR (sets >= 0)))
);

REVOKE ALL ON TABLE public.exercises FROM PUBLIC, anon, authenticated;

CREATE TABLE public.group_conversation_participants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_conversation_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.group_conversation_participants FROM PUBLIC, anon, authenticated;

CREATE TABLE public.group_conversations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.group_conversations FROM PUBLIC, anon, authenticated;

CREATE TABLE public.group_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_conversation_id uuid NOT NULL,
    sender_user_id uuid NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.group_messages FROM PUBLIC, anon, authenticated;

CREATE TABLE public.live_class_chat_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    live_class_id uuid NOT NULL,
    sender_user_id uuid NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.live_class_chat_messages FROM PUBLIC, anon, authenticated;

CREATE TABLE public.live_class_participants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    live_class_id uuid NOT NULL,
    user_id uuid NOT NULL,
    participant_role text NOT NULL,
    is_connected boolean DEFAULT false NOT NULL,
    joined_at timestamp with time zone DEFAULT now(),
    last_seen_at timestamp with time zone DEFAULT now(),
    CONSTRAINT live_class_participants_participant_role_check CHECK ((participant_role = ANY (ARRAY['teacher'::text, 'student'::text])))
);

REVOKE ALL ON TABLE public.live_class_participants FROM PUBLIC, anon, authenticated;

CREATE TABLE public.live_classes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    teacher_user_id uuid NOT NULL,
    title text NOT NULL,
    description text,
    status text DEFAULT 'scheduled'::text NOT NULL,
    started_at timestamp with time zone DEFAULT now(),
    ended_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    platform text,
    meeting_url text,
    scheduled_at timestamp with time zone,
    audience_type text,
    group_id uuid,
    student_user_id uuid,
    CONSTRAINT live_classes_audience_target_check CHECK ((((audience_type = 'group'::text) AND (group_id IS NOT NULL) AND (student_user_id IS NULL)) OR ((audience_type = 'student'::text) AND (student_user_id IS NOT NULL) AND (group_id IS NULL)) OR ((audience_type IS NULL) AND (group_id IS NULL) AND (student_user_id IS NULL)))),
    CONSTRAINT live_classes_audience_type_check CHECK ((audience_type = ANY (ARRAY['group'::text, 'student'::text]))),
    CONSTRAINT live_classes_platform_check CHECK ((platform = ANY (ARRAY['zoom'::text, 'google_meet'::text, 'instagram_live'::text, 'tiktok_live'::text]))),
    CONSTRAINT live_classes_status_check CHECK ((status = ANY (ARRAY['scheduled'::text, 'live'::text, 'ended'::text])))
);

REVOKE ALL ON TABLE public.live_classes FROM PUBLIC, anon, authenticated;

CREATE TABLE public.messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    sender_user_id uuid NOT NULL,
    body text NOT NULL,
    read_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.messages FROM PUBLIC, anon, authenticated;

CREATE TABLE public.routine_assignments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    routine_id uuid NOT NULL,
    teacher_user_id uuid NOT NULL,
    student_user_id uuid NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    notes text,
    start_date date,
    assigned_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT routine_assignments_status_check CHECK ((status = ANY (ARRAY['active'::text, 'completed'::text, 'archived'::text])))
);

REVOKE ALL ON TABLE public.routine_assignments FROM PUBLIC, anon, authenticated;

CREATE TABLE public.routine_exercises (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    routine_id uuid NOT NULL,
    exercise_id uuid NOT NULL,
    order_index integer DEFAULT 0 NOT NULL,
    sets integer,
    reps integer,
    rest_seconds integer
);

REVOKE ALL ON TABLE public.routine_exercises FROM PUBLIC, anon, authenticated;

CREATE TABLE public.routines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    level public.nivel_enum DEFAULT 'principiante'::public.nivel_enum,
    is_public boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.routines FROM PUBLIC, anon, authenticated;

CREATE TABLE public.teacher_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    display_name text NOT NULL,
    specialty text,
    bio text,
    motivation text,
    status text DEFAULT 'pending'::text NOT NULL,
    review_notes text,
    reviewed_by_user_id uuid,
    reviewed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    instagram_url text,
    tiktok_url text,
    facebook_url text,
    CONSTRAINT teacher_applications_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])))
);

REVOKE ALL ON TABLE public.teacher_applications FROM PUBLIC, anon, authenticated;

CREATE TABLE public.teacher_follows (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    teacher_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT teacher_follows_check CHECK ((user_id <> teacher_user_id))
);

REVOKE ALL ON TABLE public.teacher_follows FROM PUBLIC, anon, authenticated;

CREATE TABLE public.teacher_group_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    student_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.teacher_group_members FROM PUBLIC, anon, authenticated;

CREATE TABLE public.teacher_groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    teacher_user_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.teacher_groups FROM PUBLIC, anon, authenticated;

CREATE TABLE public.teacher_likes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    teacher_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT teacher_likes_check CHECK ((user_id <> teacher_user_id))
);

REVOKE ALL ON TABLE public.teacher_likes FROM PUBLIC, anon, authenticated;

CREATE TABLE public.teacher_student_links (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    teacher_user_id uuid NOT NULL,
    student_user_id uuid NOT NULL,
    requested_by_user_id uuid NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    review_notes text,
    approved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    group_name text,
    CONSTRAINT teacher_student_links_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])))
);

REVOKE ALL ON TABLE public.teacher_student_links FROM PUBLIC, anon, authenticated;

CREATE TABLE public.user_favorites (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    exercise_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

REVOKE ALL ON TABLE public.user_favorites FROM PUBLIC, anon, authenticated;

CREATE TABLE public.user_progress (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    routine_id uuid NOT NULL,
    completed_at timestamp with time zone DEFAULT now(),
    duration_seconds integer,
    notes text
);

REVOKE ALL ON TABLE public.user_progress FROM PUBLIC, anon, authenticated;

CREATE TABLE public.users (
    id uuid NOT NULL,
    email text NOT NULL,
    username text,
    avatar_url text,
    nivel public.nivel_enum DEFAULT 'principiante'::public.nivel_enum,
    role public.role_enum DEFAULT 'user'::public.role_enum,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    notify_message_reply boolean DEFAULT true,
    notify_routine_proposed boolean DEFAULT true
);

REVOKE ALL ON TABLE public.users FROM PUBLIC, anon, authenticated;

ALTER TABLE ONLY public.admin_logs
    ADD CONSTRAINT admin_logs_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.conversation_participants
    ADD CONSTRAINT conversation_participants_conversation_id_user_id_key UNIQUE (conversation_id, user_id);

ALTER TABLE ONLY public.conversation_participants
    ADD CONSTRAINT conversation_participants_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_teacher_user_id_student_user_id_key UNIQUE (teacher_user_id, student_user_id);

ALTER TABLE ONLY public.exercise_submissions
    ADD CONSTRAINT exercise_submissions_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.exercises
    ADD CONSTRAINT exercises_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.group_conversation_participants
    ADD CONSTRAINT group_conversation_participan_group_conversation_id_user_id_key UNIQUE (group_conversation_id, user_id);

ALTER TABLE ONLY public.group_conversation_participants
    ADD CONSTRAINT group_conversation_participants_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.group_conversations
    ADD CONSTRAINT group_conversations_group_id_key UNIQUE (group_id);

ALTER TABLE ONLY public.group_conversations
    ADD CONSTRAINT group_conversations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.group_messages
    ADD CONSTRAINT group_messages_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.live_class_chat_messages
    ADD CONSTRAINT live_class_chat_messages_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.live_class_participants
    ADD CONSTRAINT live_class_participants_live_class_id_user_id_key UNIQUE (live_class_id, user_id);

ALTER TABLE ONLY public.live_class_participants
    ADD CONSTRAINT live_class_participants_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.live_classes
    ADD CONSTRAINT live_classes_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.routine_assignments
    ADD CONSTRAINT routine_assignments_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.routine_assignments
    ADD CONSTRAINT routine_assignments_routine_id_student_user_id_key UNIQUE (routine_id, student_user_id);

ALTER TABLE ONLY public.routine_exercises
    ADD CONSTRAINT routine_exercises_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.routines
    ADD CONSTRAINT routines_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.teacher_applications
    ADD CONSTRAINT teacher_applications_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.teacher_applications
    ADD CONSTRAINT teacher_applications_user_id_key UNIQUE (user_id);

ALTER TABLE ONLY public.teacher_follows
    ADD CONSTRAINT teacher_follows_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.teacher_follows
    ADD CONSTRAINT teacher_follows_user_id_teacher_user_id_key UNIQUE (user_id, teacher_user_id);

ALTER TABLE ONLY public.teacher_group_members
    ADD CONSTRAINT teacher_group_members_group_id_student_user_id_key UNIQUE (group_id, student_user_id);

ALTER TABLE ONLY public.teacher_group_members
    ADD CONSTRAINT teacher_group_members_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.teacher_groups
    ADD CONSTRAINT teacher_groups_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.teacher_groups
    ADD CONSTRAINT teacher_groups_teacher_user_id_name_key UNIQUE (teacher_user_id, name);

ALTER TABLE ONLY public.teacher_likes
    ADD CONSTRAINT teacher_likes_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.teacher_likes
    ADD CONSTRAINT teacher_likes_user_id_teacher_user_id_key UNIQUE (user_id, teacher_user_id);

ALTER TABLE ONLY public.teacher_student_links
    ADD CONSTRAINT teacher_student_links_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.teacher_student_links
    ADD CONSTRAINT teacher_student_links_teacher_user_id_student_user_id_key UNIQUE (teacher_user_id, student_user_id);

ALTER TABLE ONLY public.user_favorites
    ADD CONSTRAINT user_favorites_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.user_favorites
    ADD CONSTRAINT user_favorites_user_id_exercise_id_key UNIQUE (user_id, exercise_id);

ALTER TABLE ONLY public.user_progress
    ADD CONSTRAINT user_progress_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.admin_logs
    ADD CONSTRAINT admin_logs_admin_id_fkey FOREIGN KEY (admin_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.conversation_participants
    ADD CONSTRAINT conversation_participants_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES public.conversations(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.conversation_participants
    ADD CONSTRAINT conversation_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_student_user_id_fkey FOREIGN KEY (student_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_teacher_user_id_fkey FOREIGN KEY (teacher_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.exercise_submissions
    ADD CONSTRAINT exercise_submissions_proposed_by_user_id_fkey FOREIGN KEY (proposed_by_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.exercise_submissions
    ADD CONSTRAINT exercise_submissions_published_exercise_id_fkey FOREIGN KEY (published_exercise_id) REFERENCES public.exercises(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.exercise_submissions
    ADD CONSTRAINT exercise_submissions_reviewed_by_user_id_fkey FOREIGN KEY (reviewed_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.exercises
    ADD CONSTRAINT exercises_owner_user_id_fkey FOREIGN KEY (owner_user_id) REFERENCES public.users(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.group_conversation_participants
    ADD CONSTRAINT group_conversation_participants_group_conversation_id_fkey FOREIGN KEY (group_conversation_id) REFERENCES public.group_conversations(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.group_conversation_participants
    ADD CONSTRAINT group_conversation_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.group_conversations
    ADD CONSTRAINT group_conversations_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.teacher_groups(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.group_messages
    ADD CONSTRAINT group_messages_group_conversation_id_fkey FOREIGN KEY (group_conversation_id) REFERENCES public.group_conversations(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.group_messages
    ADD CONSTRAINT group_messages_sender_user_id_fkey FOREIGN KEY (sender_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.live_class_chat_messages
    ADD CONSTRAINT live_class_chat_messages_live_class_id_fkey FOREIGN KEY (live_class_id) REFERENCES public.live_classes(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.live_class_chat_messages
    ADD CONSTRAINT live_class_chat_messages_sender_user_id_fkey FOREIGN KEY (sender_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.live_class_participants
    ADD CONSTRAINT live_class_participants_live_class_id_fkey FOREIGN KEY (live_class_id) REFERENCES public.live_classes(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.live_class_participants
    ADD CONSTRAINT live_class_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.live_classes
    ADD CONSTRAINT live_classes_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.teacher_groups(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.live_classes
    ADD CONSTRAINT live_classes_student_user_id_fkey FOREIGN KEY (student_user_id) REFERENCES public.users(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.live_classes
    ADD CONSTRAINT live_classes_teacher_user_id_fkey FOREIGN KEY (teacher_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES public.conversations(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_sender_user_id_fkey FOREIGN KEY (sender_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.routine_assignments
    ADD CONSTRAINT routine_assignments_routine_id_fkey FOREIGN KEY (routine_id) REFERENCES public.routines(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.routine_assignments
    ADD CONSTRAINT routine_assignments_student_user_id_fkey FOREIGN KEY (student_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.routine_assignments
    ADD CONSTRAINT routine_assignments_teacher_user_id_fkey FOREIGN KEY (teacher_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.routine_exercises
    ADD CONSTRAINT routine_exercises_exercise_id_fkey FOREIGN KEY (exercise_id) REFERENCES public.exercises(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.routine_exercises
    ADD CONSTRAINT routine_exercises_routine_id_fkey FOREIGN KEY (routine_id) REFERENCES public.routines(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.routines
    ADD CONSTRAINT routines_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_applications
    ADD CONSTRAINT teacher_applications_reviewed_by_user_id_fkey FOREIGN KEY (reviewed_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.teacher_applications
    ADD CONSTRAINT teacher_applications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_follows
    ADD CONSTRAINT teacher_follows_teacher_user_id_fkey FOREIGN KEY (teacher_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_follows
    ADD CONSTRAINT teacher_follows_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_group_members
    ADD CONSTRAINT teacher_group_members_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.teacher_groups(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_group_members
    ADD CONSTRAINT teacher_group_members_student_user_id_fkey FOREIGN KEY (student_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_groups
    ADD CONSTRAINT teacher_groups_teacher_user_id_fkey FOREIGN KEY (teacher_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_likes
    ADD CONSTRAINT teacher_likes_teacher_user_id_fkey FOREIGN KEY (teacher_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_likes
    ADD CONSTRAINT teacher_likes_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_student_links
    ADD CONSTRAINT teacher_student_links_requested_by_user_id_fkey FOREIGN KEY (requested_by_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_student_links
    ADD CONSTRAINT teacher_student_links_student_user_id_fkey FOREIGN KEY (student_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.teacher_student_links
    ADD CONSTRAINT teacher_student_links_teacher_user_id_fkey FOREIGN KEY (teacher_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.user_favorites
    ADD CONSTRAINT user_favorites_exercise_id_fkey FOREIGN KEY (exercise_id) REFERENCES public.exercises(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.user_favorites
    ADD CONSTRAINT user_favorites_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.user_progress
    ADD CONSTRAINT user_progress_routine_id_fkey FOREIGN KEY (routine_id) REFERENCES public.routines(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.user_progress
    ADD CONSTRAINT user_progress_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

CREATE INDEX idx_admin_logs_admin_id ON public.admin_logs USING btree (admin_id);

CREATE INDEX idx_admin_logs_created_at ON public.admin_logs USING btree (created_at);

CREATE INDEX idx_conversation_participants_user ON public.conversation_participants USING btree (user_id);

CREATE INDEX idx_conversations_student ON public.conversations USING btree (student_user_id);

CREATE INDEX idx_conversations_teacher ON public.conversations USING btree (teacher_user_id);

CREATE INDEX idx_exercise_submissions_proposed_by ON public.exercise_submissions USING btree (proposed_by_user_id);

CREATE INDEX idx_exercise_submissions_reviewed_by ON public.exercise_submissions USING btree (reviewed_by_user_id);

CREATE INDEX idx_exercise_submissions_status ON public.exercise_submissions USING btree (status);

CREATE INDEX idx_exercises_category ON public.exercises USING btree (category);

CREATE INDEX idx_exercises_difficulty ON public.exercises USING btree (difficulty);

CREATE INDEX idx_exercises_is_active ON public.exercises USING btree (is_active);

CREATE INDEX idx_exercises_name ON public.exercises USING btree (name);

CREATE INDEX idx_exercises_owner_user_id ON public.exercises USING btree (owner_user_id);

CREATE INDEX idx_group_messages_conversation ON public.group_messages USING btree (group_conversation_id, created_at DESC);

CREATE INDEX idx_live_class_chat_messages_live_class ON public.live_class_chat_messages USING btree (live_class_id, created_at DESC);

CREATE INDEX idx_live_class_participants_live_class ON public.live_class_participants USING btree (live_class_id);

CREATE INDEX idx_live_classes_status ON public.live_classes USING btree (status);

CREATE INDEX idx_live_classes_teacher ON public.live_classes USING btree (teacher_user_id, created_at DESC);

CREATE INDEX idx_messages_conversation ON public.messages USING btree (conversation_id, created_at DESC);

CREATE INDEX idx_routine_assignments_routine ON public.routine_assignments USING btree (routine_id);

CREATE INDEX idx_routine_assignments_student ON public.routine_assignments USING btree (student_user_id, status, assigned_at DESC);

CREATE INDEX idx_routine_assignments_teacher ON public.routine_assignments USING btree (teacher_user_id, status, assigned_at DESC);

CREATE INDEX idx_routine_exercises_routine_id ON public.routine_exercises USING btree (routine_id);

CREATE INDEX idx_routines_is_public ON public.routines USING btree (is_public);

CREATE INDEX idx_routines_user_id ON public.routines USING btree (user_id);

CREATE INDEX idx_teacher_applications_status ON public.teacher_applications USING btree (status);

CREATE INDEX idx_teacher_follows_teacher ON public.teacher_follows USING btree (teacher_user_id);

CREATE INDEX idx_teacher_follows_user ON public.teacher_follows USING btree (user_id);

CREATE INDEX idx_teacher_group_members_group ON public.teacher_group_members USING btree (group_id, created_at DESC);

CREATE INDEX idx_teacher_group_members_student ON public.teacher_group_members USING btree (student_user_id);

CREATE INDEX idx_teacher_groups_teacher ON public.teacher_groups USING btree (teacher_user_id, created_at DESC);

CREATE INDEX idx_teacher_likes_teacher ON public.teacher_likes USING btree (teacher_user_id);

CREATE INDEX idx_teacher_likes_user ON public.teacher_likes USING btree (user_id);

CREATE INDEX idx_teacher_student_links_status ON public.teacher_student_links USING btree (status);

CREATE INDEX idx_teacher_student_links_student ON public.teacher_student_links USING btree (student_user_id);

CREATE INDEX idx_teacher_student_links_teacher ON public.teacher_student_links USING btree (teacher_user_id);

CREATE INDEX idx_user_favorites_user_id ON public.user_favorites USING btree (user_id);

CREATE INDEX idx_user_progress_completed_at ON public.user_progress USING btree (completed_at);

CREATE INDEX idx_user_progress_user_id ON public.user_progress USING btree (user_id);

CREATE INDEX idx_users_email ON public.users USING btree (email);

CREATE INDEX idx_users_role ON public.users USING btree (role);

CREATE INDEX idx_users_username ON public.users USING btree (username);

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

