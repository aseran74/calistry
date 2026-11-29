import 'package:flutter/material.dart';
import 'package:calistenia_app/core/theme/clay.dart';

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
            Image.asset(
              Clay.logoAsset,
              width: 360,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                width: 360,
                height: 192,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF111111), Color(0xFF1E1E1E)],
                  ),
                ),
                child: const Icon(
                  Icons.fitness_center_rounded,
                  size: 88,
                  color: Color(0xFF00FF87),
                ),
              ),
            ),
            const SizedBox(height: 20),
            CircularProgressIndicator(
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Calistry',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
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
