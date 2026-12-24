import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:calistenia_app/core/theme/theme.dart';
import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';
import 'package:calistenia_app/features/auth/domain/models/auth_session.dart';
import 'package:calistenia_app/features/home/presentation/screens/home_screen.dart';
import 'package:calistenia_app/features/planning/presentation/providers/planning_provider.dart';
import 'package:calistenia_app/features/progress/presentation/providers/progress_provider.dart';
import 'package:calistenia_app/features/routines/domain/models/routine.dart';
import 'package:calistenia_app/features/routines/domain/models/routine_exercise_item.dart';
import 'package:calistenia_app/features/routines/presentation/providers/routines_provider.dart';
import 'package:calistenia_app/features/marketing/presentation/screens/landing_screen.dart';

class _User extends ChangeNotifier implements AuthController {
  @override
  AuthSession get session => const AuthSession(
      accessToken: '',
      refreshToken: '',
      user: AuthUser(id: 'example', email: 'alex@example.org'));
  @override
  bool get isTeacher => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const demo = Routine(
    id: 'demo',
    userId: 'example',
    name: 'Fuerza de tren superior',
    level: 'Intermedio',
    isPublic: false);
void main() {
  for (final width in [360.0, 1260.0]) {
    testWidgets('Inicio sin historial a $width px', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      const capture = bool.fromEnvironment('PREVIEW');
      if (capture) {
        await tester.runAsync(() async {
          for (final entry in {
            'Space Grotesk': 'assets/fonts/SpaceGrotesk.ttf',
            'Inter': 'assets/fonts/Inter.ttf',
            'MaterialIcons': 'fonts/MaterialIcons-Regular.otf'
          }.entries) {
            await (FontLoader(entry.key)..addFont(rootBundle.load(entry.value)))
                .load();
          }
        });
      }
      final key = GlobalKey();
      await tester.pumpWidget(ProviderScope(
          overrides: [
            authControllerProvider.overrideWith((ref) => _User()),
            planningSlotsProvider.overrideWith((ref) {
              final n = PlanningSlotsNotifier(ref);
              n.state = const AsyncData([]);
              return n;
            }),
            routinesListProvider.overrideWith((ref, tab) async => [demo]),
            assignedRoutinesProvider.overrideWith((ref) async => []),
            userProgressListProvider.overrideWith((ref) async => []),
            routineDetailProvider.overrideWith((ref, id) async => (
                  routine: demo,
                  exercises: List.generate(
                      6,
                      (i) => RoutineExerciseItem(
                          id: '$i',
                          routineId: id,
                          exerciseId: '$i',
                          orderIndex: i))
                ))
          ],
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.dark,
              home: RepaintBoundary(key: key, child: const HomeScreen()))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Tu progreso empieza hoy'), findsOneWidget);
      expect(find.text('Empezar entrenamiento'), findsOneWidget);
      expect(find.text('Mis habilidades'), findsOneWidget);
      if (capture) {
        await tester.runAsync(() async {
          await precacheImage(const AssetImage('assets/branding/strength.jpg'),
              key.currentContext!);
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await screenshot(tester, key, width == 360 ? 'mobile' : 'desktop');
      }
      await tester.ensureVisible(find.text('Dominada'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Dominada'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.ensureVisible(find.text('Remo invertido'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Remo invertido'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('1/4'), findsOneWidget);
      if (capture && width > 1000) {
        final landingKey = GlobalKey();
        await tester.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            home: RepaintBoundary(
                key: landingKey, child: const LandingScreen())));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.runAsync(() async {
          for (final file in ['training.png', 'strength.jpg', 'movement.jpg']) {
            await precacheImage(AssetImage('assets/branding/$file'),
                landingKey.currentContext!);
          }
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await screenshot(tester, landingKey, 'landing');
      }
    });
  }
}

Future<void> screenshot(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('build/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
