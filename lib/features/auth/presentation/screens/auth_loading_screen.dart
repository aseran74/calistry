import 'package:calistenia_app/core/widgets/calistry_mark.dart';
import 'package:flutter/material.dart';

class AuthLoadingScreen extends StatelessWidget {
  const AuthLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CalistryMark(),
            const SizedBox(height: 20),
            CircularProgressIndicator(
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 8),
            Text(
              'Comprobando sesión...',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
