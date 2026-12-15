-- Fase 1 calistry chunk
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

