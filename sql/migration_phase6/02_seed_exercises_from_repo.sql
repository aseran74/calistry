-- Bootstrap catálogo desde supabase/migrations/001_calistenia_schema.sql
-- NO es dump de producción InsForge (UUIDs nuevos). Idempotente si ya hay filas.

DO $$
BEGIN
  IF (SELECT count(*) FROM public.exercises) > 0 THEN
    RAISE NOTICE 'skip seed: public.exercises already has % rows', (SELECT count(*) FROM public.exercises);
    RETURN;
  END IF;

  INSERT INTO public.exercises (name, description, category, difficulty, muscle_groups, duration_seconds) VALUES
  ('Flexiones (Push-ups)', 'Ejercicio básico de empuje horizontal. Mantén el cuerpo recto y baja el pecho hasta casi tocar el suelo.', 'fuerza', 'principiante', ARRAY['pecho', 'tríceps', 'hombros'], 60),
  ('Dominadas (Pull-ups)', 'Tirón vertical agarre prono. Sube hasta que la barbilla supere la barra.', 'fuerza', 'intermedio', ARRAY['espalda', 'bíceps'], 45),
  ('Fondos en paralelas (Dips)', 'Descenso entre barras paralelas. Trabaja tríceps y pecho.', 'fuerza', 'intermedio', ARRAY['tríceps', 'pecho', 'hombros'], 45),
  ('Plancha (Plank)', 'Mantén posición de flexión apoyado en antebrazos. Core estático.', 'fuerza', 'principiante', ARRAY['core', 'abdominales'], 60),
  ('Sentadilla con peso corporal', 'Sentadilla profunda sin carga externa. Piernas y glúteos.', 'fuerza', 'principiante', ARRAY['cuádriceps', 'glúteos', 'isquiotibiales'], 60),
  ('Burpees', 'Flexión + salto + sentadilla. Ejercicio completo de cuerpo entero y cardio.', 'cardio', 'intermedio', ARRAY['cuerpo completo'], 45),
  ('L-sit', 'Mantén piernas en L apoyado en paralelas o suelo. Fuerza de core y flexores de cadera.', 'fuerza', 'avanzado', ARRAY['core', 'flexores cadera', 'tríceps'], 30),
  ('Muscle-up', 'Transición de dominada a fondo en barra. Requiere fuerza y técnica.', 'fuerza', 'avanzado', ARRAY['espalda', 'bíceps', 'tríceps', 'hombros'], 30),
  ('Puente (Bridge)', 'Arqueo dorsal desde el suelo. Mejora movilidad y extensión de columna.', 'movilidad', 'principiante', ARRAY['espalda', 'cuádriceps'], 60),
  ('Pino contra la pared (Handstand)', 'Vertical contra la pared. Fuerza de hombros y control.', 'fuerza', 'avanzado', ARRAY['hombros', 'core'], 45);

  RAISE NOTICE 'seeded % exercises from repo migration 001', (SELECT count(*) FROM public.exercises);
END $$;
