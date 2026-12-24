import 'package:calistenia_app/core/widgets/calistry_mark.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:calistenia_app/core/router/route_paths.dart';

import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialSignUp = false});
  final bool initialSignUp;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _appVersionLine;
  late bool _isSignUp;
  bool _obscure = true;
  bool _validate = false;
  bool _google = false;

  void _switchMode(bool signup) {
    FocusScope.of(context).unfocus();
    setState(() {
      _isSignUp = signup;
      _validate = false;
      _obscure = true;
      _passwordController.clear();
    });
  }

  @override
  void didUpdateWidget(LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSignUp != oldWidget.initialSignUp) {
      _switchMode(widget.initialSignUp);
    }
  }

  late final AnimationController _enter;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialSignUp;
    _loadAppVersion();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _fade = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic));
    _enter.forward();
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        // versionName + versionCode (Play Console)
        _appVersionLine = 'Versión ${info.version} (${info.buildNumber})';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _appVersionLine = 'Versión 1.8.5 (15)');
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _sending = false;
  Future<void> _recover() async {
    final email = _emailController.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Escribe tu correo para recibir el enlace.')));
      return;
    }
    setState(() => _sending = true);
    var message =
        'Si existe una cuenta, recibirás un enlace para cambiar la contraseña.';
    try {
      await ref.read(authApiProvider).requestPasswordReset(email);
    } catch (_) {
      message =
          'No se pudo enviar el enlace. Vuelve a intentarlo en unos minutos.';
    }
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (ref.read(authControllerProvider).busy) return;
    setState(() {
      _validate = true;
      _google = false;
    });
    if (!_formKey.currentState!.validate()) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final auth = ref.read(authControllerProvider);
    if (_isSignUp) {
      await auth.signUpWithEmail(email: email, password: password);
    } else {
      await auth.signInWithEmail(email: email, password: password);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    ref.listen(authControllerProvider, (previous, next) {
      // No exigir !busy: tras Google OAuth a veces llega authenticated
      // con busy=true y, al bajar busy, previous ya estaba autenticado
      // y se saltaba la navegación (usuario veía login hasta reiniciar).
      if (!next.isAuthenticated) return;
      if (previous?.isAuthenticated == true) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final role = next.session?.user.role ?? '';
        if (role == 'admin' || role == 'moderator') {
          context.go('/admin');
        } else if (role == 'teacher') {
          context.go('/teacher');
        } else {
          context.go('/user');
        }
      });
    });

    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    final isDesktop = width >= 900;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: const Color(0xFF080D0B),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            // En pantallas muy anchas el layout no se estira de borde a borde.
            final shellMax = w >= 1600 ? 1480.0 : (w >= 1200 ? 1280.0 : w);
            final brandPadH = w >= 1200 ? 64.0 : 48.0;
            final formPadH = w >= 1200 ? 56.0 : 40.0;
            final outerGap = ((w - shellMax) / 2).clamp(0.0, 120.0);

            return ColoredBox(
              color: const Color(0xFF050605),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: outerGap),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: shellMax),
                    child: ClipRRect(
                      borderRadius: outerGap > 0
                          ? BorderRadius.circular(28)
                          : BorderRadius.zero,
                      child: SizedBox(
                        height: constraints.maxHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 11,
                              child: _BrandPanel(
                                horizontalPadding: brandPadH,
                              ),
                            ),
                            Expanded(
                              flex: 9,
                              child: ColoredBox(
                                color: const Color(0xFF080D0B),
                                child: FadeTransition(
                                  opacity: _fade,
                                  child: SlideTransition(
                                    position: _slide,
                                    child: Center(
                                      child: SingleChildScrollView(
                                        padding: EdgeInsets.fromLTRB(
                                          formPadH,
                                          40,
                                          formPadH,
                                          40,
                                        ),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 400,
                                          ),
                                          child: AutofillGroup(
                                            child: Form(
                                              autovalidateMode: _validate
                                                  ? AutovalidateMode
                                                      .onUserInteraction
                                                  : AutovalidateMode.disabled,
                                              key: _formKey,
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: _buildFormChildren(
                                                  context,
                                                  theme,
                                                  auth,
                                                  isDesktop: true,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF080D0B),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: width >= 600 ? 40 : 24,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AutofillGroup(
                    child: Form(
                      autovalidateMode: _validate
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: _buildFormChildren(
                          context,
                          theme,
                          auth,
                          isDesktop: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFormChildren(
    BuildContext context,
    ThemeData theme,
    AuthController auth, {
    required bool isDesktop,
  }) {
    return [
      if (isDesktop)
        const Align(
            alignment: Alignment.centerLeft, child: CalistryMark(width: 192))
      else
        ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(alignment: Alignment.centerLeft, children: [
              Image.asset('assets/branding/lever.jpg',
                  height: 104,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -.42),
                  excludeFromSemantics: true),
              const Positioned.fill(
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                Color(0xff081812),
                Color(0xC2081812),
                Colors.transparent
              ], stops: [
                0,
                .43,
                1
              ])))),
              const Padding(padding: EdgeInsets.all(16), child: CalistryMark())
            ])),
      const SizedBox(height: 22),
      Text(_isSignUp ? 'Crea tu cuenta' : 'Inicia sesión',
          style: theme.textTheme.headlineMedium?.copyWith(
              fontFamily: "Gilroy",
              fontSize: isDesktop ? 40 : 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -.8,
              color: Colors.white)),
      const SizedBox(height: 8),
      Text(
          _isSignUp
              ? 'Empieza a organizar tus entrenamientos.'
              : 'Accede a tus rutinas y a tu progreso.',
          textAlign: isDesktop ? TextAlign.start : TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white70)),
      const SizedBox(height: 28),
      Align(
          alignment: Alignment.centerLeft,
          child: Text('Correo electrónico', style: theme.textTheme.labelLarge)),
      const SizedBox(height: 6),
      TextFormField(
        key: ValueKey('email-$_isSignUp'),
        enabled: !auth.busy,
        autofillHints: const [AutofillHints.username, AutofillHints.email],
        autocorrect: false,
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          hintText: 'nombre@correo.com',
          fillColor: Color(0xFF121D19),
          prefixIcon: Icon(Icons.mail_outline),
        ),
        validator: (value) {
          final email = value?.trim() ?? '';
          if (!RegExp(r'^[^\s@]+@[^\s@]+$').hasMatch(email)) {
            return 'Introduce un correo válido.';
          }
          return null;
        },
      ),
      const SizedBox(height: 14),
      Align(
          alignment: Alignment.centerLeft,
          child: Text('Contraseña', style: theme.textTheme.labelLarge)),
      const SizedBox(height: 6),
      TextFormField(
        key: ValueKey('password-$_isSignUp'),
        enabled: !auth.busy,
        controller: _passwordController,
        autofillHints: [
          _isSignUp ? AutofillHints.newPassword : AutofillHints.password
        ],
        enableSuggestions: false,
        autocorrect: false,
        obscureText: _obscure,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          fillColor: const Color(0xFF121D19),
          hintText: 'Tu contraseña',
          helperText: _isSignUp ? 'Usa al menos 6 caracteres.' : null,
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
              tooltip: _obscure ? 'Mostrar contraseña' : 'Ocultar contraseña',
              onPressed:
                  auth.busy ? null : () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined)),
        ),
        validator: (value) {
          final password = value ?? '';
          if (password.isEmpty) {
            return 'Introduce tu contraseña.';
          }
          if (_isSignUp && password.length < 6) {
            return 'Mínimo 6 caracteres.';
          }
          return null;
        },
        onFieldSubmitted: (_) => _submit(),
      ),
      if (!_isSignUp)
        Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: auth.busy || _sending ? null : _recover,
                child: Text(
                    _sending ? 'Enviando…' : '¿Has olvidado tu contraseña?'))),
      const SizedBox(height: 14),
      ConstrainedBox(
        constraints:
            const BoxConstraints(minHeight: 52, minWidth: double.infinity),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF36F59A),
              foregroundColor: const Color(0xFF04210F),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          onPressed: auth.busy ? null : _submit,
          icon: auth.busy && !_google
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.arrow_forward_rounded),
          iconAlignment: IconAlignment.end,
          label: Text(_isSignUp ? 'Crear cuenta' : 'Iniciar sesión'),
        ),
      ),
      const SizedBox(height: 8),
      const Row(children: [
        Expanded(child: Divider(color: Colors.white24)),
        Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text('o', style: TextStyle(color: Colors.white70))),
        Expanded(child: Divider(color: Colors.white24))
      ]),
      const SizedBox(height: 8),
      ConstrainedBox(
        constraints:
            const BoxConstraints(minHeight: 52, minWidth: double.infinity),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white38),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          onPressed: auth.busy
              ? null
              : () {
                  setState(() => _google = true);
                  auth.signInWithGoogle();
                },
          icon: Image.asset('assets/branding/google_g.png',
              width: 20, height: 20),
          label: Text(
            auth.busy && _google
                ? 'Conectando con Google...'
                : 'Continuar con Google',
          ),
        ),
      ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: auth.busy ? null : () => _switchMode(!_isSignUp),
        child: Text(
          _isSignUp
              ? '¿Ya tienes cuenta? Inicia sesión'
              : '¿No tienes cuenta? Regístrate',
        ),
      ),
      const SizedBox(height: 8),
      if (auth.errorMessage != null &&
          auth.errorMessage!.trim().isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
          auth.errorMessage!,
          textAlign: isDesktop ? TextAlign.start : TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      ],
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        alignment: isDesktop ? WrapAlignment.start : WrapAlignment.center,
        children: [
          TextButton(
            onPressed: () => context.push(kPrivacyPath),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              minimumSize: const Size(48, 48),
            ),
            child: const Text('Política de privacidad'),
          ),
          if (kIsWeb)
            TextButton.icon(
              onPressed: () => context.go('/welcome'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                minimumSize: const Size(48, 48),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Volver a la portada'),
            ),
        ],
      ),
      if (_appVersionLine != null) ...[
        const SizedBox(height: 28),
        Text(
          _appVersionLine!,
          textAlign: isDesktop ? TextAlign.start : TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
          ),
        ),
      ],
    ];
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.horizontalPadding});

  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      Image.asset('assets/branding/lever.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(0, -.55),
          excludeFromSemantics: true),
      const DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xF5060D0D)],
                  stops: [.38, 1]))),
      Positioned(
          left: horizontalPadding,
          right: horizontalPadding,
          bottom: 48,
          child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomLeft,
              child: Text.rich(
                  const TextSpan(text: 'Tu cuerpo.\nTu ritmo.\n', children: [
                    TextSpan(
                        text: 'Tu progreso.',
                        style: TextStyle(color: Color(0xFF36F59A)))
                  ]),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontFamily: "Gilroy",
                      fontSize: 58,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: Colors.white))))
    ]);
  }
}
