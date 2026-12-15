import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:calistenia_app/core/router/app_router.dart';
import 'package:calistenia_app/core/theme/theme.dart';

import 'features/auth/presentation/providers/auth_controller.dart';

final recoveringPassword = ValueNotifier(false);

class CalisteniaApp extends ConsumerWidget {
  const CalisteniaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Calistry',
      builder: (context, child) => ValueListenableBuilder<bool>(
          valueListenable: recoveringPassword,
          builder: (_, active, __) =>
              active ? Navigator(onGenerateRoute: _newPasswordRoute) : child!),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}

Route<void> _newPasswordRoute(RouteSettings settings) =>
    MaterialPageRoute<void>(builder: (_) => const _NewPassword());

class _NewPassword extends ConsumerStatefulWidget {
  const _NewPassword();
  @override
  ConsumerState<_NewPassword> createState() => _NewPasswordState();
}

class _NewPasswordState extends ConsumerState<_NewPassword> {
  final password = TextEditingController();
  bool saving = false;
  String? error;
  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (password.text.length < 6) {
      setState(() => error = 'Usa al menos 6 caracteres.');
      return;
    }
    setState(() => saving = true);
    try {
      await ref.read(authApiProvider).changePassword(password.text);
      if (mounted) recoveringPassword.value = false;
    } catch (_) {
      if (mounted)
        setState(() {
          saving = false;
          error =
              'No se pudo cambiar la contraseña. Prueba otra o solicita un nuevo enlace.';
        });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Nueva contraseña',
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
                            const SizedBox(height: 20),
                            TextField(
                                controller: password,
                                obscureText: true,
                                enabled: !saving,
                                autofillHints: const [
                                  AutofillHints.newPassword
                                ],
                                decoration: InputDecoration(
                                    hintText: 'Mínimo 6 caracteres',
                                    errorText: error,
                                    errorMaxLines: 4)),
                            const SizedBox(height: 16),
                            FilledButton(
                                onPressed: saving ? null : save,
                                child: const Text('Guardar contraseña')),
                            TextButton(
                                onPressed: saving
                                    ? null
                                    : () => recoveringPassword.value = false,
                                child: const Text('Cancelar'))
                          ]))))));
}
