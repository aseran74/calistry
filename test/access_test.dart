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
  for (final width in [320.0, 1024.0, 1280.0, 1920.0]) {
    testWidgets('Portada y registro a ${width}px', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 740);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: LandingScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Crear cuenta'), findsWidgets);
      final photo = find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image == const AssetImage('assets/branding/training.png'));
      final before = tester.getRect(photo);
      final steps = find.text('Tu calistenia en 5 pasos');
      if (width >= 760) {
        expect(before.left, 0);
        expect(tester.getRect(steps).left, greaterThan(before.right));
        expect(find.text('Cómo funciona'), findsNothing);
        await tester.scrollUntilVisible(
            find.text('Ir al inicio de sesión'), 350,
            scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        expect(tester.getRect(photo), before);
      } else {
        await tester.ensureVisible(find.text('Cómo funciona'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cómo funciona').hitTestable());
        await tester.pumpAndSettle();
        expect(steps.hitTestable(), findsOneWidget);
      }
      await tester.pumpWidget(ProviderScope(overrides: [
        authControllerProvider.overrideWith((ref) => _IdleAuth())
      ], child: const MaterialApp(home: LoginScreen(initialSignUp: true))));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mostrar contraseña'));
      await tester.pump();
      expect(find.byTooltip('Ocultar contraseña'), findsOneWidget);
      await tester.ensureVisible(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear cuenta').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Introduce un correo válido.'), findsOneWidget);
    });
  }
}
