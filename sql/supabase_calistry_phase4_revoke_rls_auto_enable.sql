-- Fase 4: rls_auto_enable no debe ser ejecutable vía PostgREST.
-- Aplicada como migration phase4_revoke_rls_auto_enable_execute.

REVOKE EXECUTE ON FUNCTION public.rls_auto_enable() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.rls_auto_enable() FROM anon;
REVOKE EXECUTE ON FUNCTION public.rls_auto_enable() FROM authenticated;
