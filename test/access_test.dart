import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';
import 'package:calistenia_app/features/auth/presentation/screens/login_screen.dart';
import 'package:calistenia_app/features/marketing/presentation/screens/landing_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _IdleAuth extends ChangeNotifier implements AuthController {
  @override
  bool get busy => false;
  @override
  String? get errorMessage => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final width in [320.0, 1280.0]) {
    testWidgets('Portada y registro a ${width}px', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: LandingScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Crear cuenta'), findsWidgets);
      final photo = find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image == const AssetImage('assets/branding/training.png'));
      final before = tester.getRect(photo);
      if (width >= 760) expect(before.left, greaterThan(width / 2));
      await tester.ensureVisible(find.text('Cómo funciona'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cómo funciona').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Cómo funciona Calistry').hitTestable(), findsOneWidget);
      if (width >= 760) expect(tester.getRect(photo), before);
      await tester.pumpWidget(ProviderScope(overrides: [
        authControllerProvider.overrideWith((ref) => _IdleAuth())
      ], child: const MaterialApp(home: LoginScreen(initialSignUp: true))));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mostrar contraseña'));
      await tester.pump();
      expect(find.byTooltip('Ocultar contraseña'), findsOneWidget);
      await tester.ensureVisible(find.text('Crear cuenta'));
      await tester.tap(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('Introduce un correo válido.'), findsOneWidget);
    });
  }
}
