-- =====================================================================
-- Calistenia · esquema public (extraído del dump de InsForge)
-- Orden: enums -> tablas -> constraints -> funciones -> índices -> RLS -> políticas -> storage
-- =====================================================================

-- 1) ENUMS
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

-- 2) TABLAS
CREATE TABLE public.admin_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid NOT NULL,
    action text NOT NULL,
    target_type text,
    target_id text,
    details jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.conversation_participants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    user_id uuid NOT NULL,
    participant_role text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT conversation_participants_participant_role_check CHECK ((participant_role = ANY (ARRAY['teacher'::text, 'student'::text])))
);

CREATE TABLE public.conversations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    teacher_user_id uuid NOT NULL,
    student_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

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

CREATE TABLE public.group_conversation_participants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_conversation_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.group_conversations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.group_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_conversation_id uuid NOT NULL,
    sender_user_id uuid NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.live_class_chat_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    live_class_id uuid NOT NULL,
    sender_user_id uuid NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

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

CREATE TABLE public.messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    sender_user_id uuid NOT NULL,
    body text NOT NULL,
    read_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now()
);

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

CREATE TABLE public.routine_exercises (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    routine_id uuid NOT NULL,
    exercise_id uuid NOT NULL,
    order_index integer DEFAULT 0 NOT NULL,
    sets integer,
    reps integer,
    rest_seconds integer
);

CREATE TABLE public.routines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    level public.nivel_enum DEFAULT 'principiante'::public.nivel_enum,
    is_public boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);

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

CREATE TABLE public.teacher_follows (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    teacher_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT teacher_follows_check CHECK ((user_id <> teacher_user_id))
);

CREATE TABLE public.teacher_group_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    student_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.teacher_groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    teacher_user_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.teacher_likes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    teacher_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT teacher_likes_check CHECK ((user_id <> teacher_user_id))
);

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

CREATE TABLE public.user_favorites (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    exercise_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.user_progress (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    routine_id uuid NOT NULL,
    completed_at timestamp with time zone DEFAULT now(),
    duration_seconds integer,
    notes text
);

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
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
