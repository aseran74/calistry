import 'auth_fakes.dart';
import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:calistenia_app/app.dart';

void main() {
  testWidgets('La app monta el router principal', (WidgetTester tester) async {
    final api = Api();
    final store = Store()..read.complete(null);
    addTearDown(api.events.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authApiProvider.overrideWithValue(api),
          authStorageProvider.overrideWithValue(store),
        ],
        child: const CalisteniaApp(),
      ),
    );

    expect(find.byType(CalisteniaApp), findsOneWidget);
  });
}
