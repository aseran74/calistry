-- Plantilla: crear auth.users + identities con UUID fijo (mismo que InsForge).
-- Sustituir placeholders; NO commitear dumps reales con PII si el repo es público.
-- MCP execute_sql (rol postgres) puede ejecutar esto en calistry.
-- Passwords: encrypted_password vacío / random → usuario debe resetear.

-- Ejemplo (1 usuario):
/*
INSERT INTO auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at,
  confirmation_token,
  recovery_token,
  email_change_token_new,
  email_change
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  '00000000-0000-0000-0000-000000000001', -- MISMO UUID que public.users / InsForge
  'authenticated',
  'authenticated',
  'user@example.com',
  crypt(gen_random_uuid()::text, gen_salt('bf')), -- password desconocido → forzar reset
  now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{}'::jsonb,
  now(),
  now(),
  '',
  '',
  '',
  ''
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO auth.identities (
  id,
  user_id,
  identity_data,
  provider,
  provider_id,
  last_sign_in_at,
  created_at,
  updated_at
) VALUES (
  gen_random_uuid(),
  '00000000-0000-0000-0000-000000000001',
  jsonb_build_object('sub', '00000000-0000-0000-0000-000000000001', 'email', 'user@example.com'),
  'email',
  '00000000-0000-0000-0000-000000000001',
  now(),
  now(),
  now()
)
ON CONFLICT DO NOTHING;
*/

-- Tras auth: INSERT INTO public.users (...) con el mismo id.
