import 'package:calistenia_app/core/widgets/calistry_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:calistenia_app/core/shell/student_shell_layout.dart';
import 'package:calistenia_app/core/theme/clay.dart';
import 'package:calistenia_app/core/theme/theme.dart';
import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';

class MainShell extends ConsumerWidget {
  const MainShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const _navItems = <_NavItemData>[
    _NavItemData(
      label: 'Inicio',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    _NavItemData(
      label: 'Ejercicios',
      icon: Icons.fitness_center_outlined,
      selectedIcon: Icons.fitness_center_rounded,
    ),
    _NavItemData(
      label: 'Entrenar',
      icon: Icons.play_arrow_rounded,
      selectedIcon: Icons.play_arrow_rounded,
    ),
    _NavItemData(
      label: 'Calendario',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
    ),
    _NavItemData(
      label: 'Perfil',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final useBottom = StudentShellLayout.useBottomNavigationBar(context);
    final auth = ref.watch(authControllerProvider);
    final email = auth.session?.user.email ?? '';
    final displayName = email.contains('@')
        ? email.split('@').first
        : (email.isEmpty ? 'atleta' : email);

    if (useBottom) {
      return Scaffold(
        backgroundColor: Clay.canvas,
        body: navigationShell,
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(0, 0, 0, 4),
          child: DecoratedBox(
            decoration: Clay.panelDecoration(
              color: Clay.panelRaised,
              radius: Clay.radiusXl,
              glow: false,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Clay.radiusXl),
              child: NavigationBar(
                labelTextStyle: WidgetStatePropertyAll(TextStyle(
                    fontSize:
                        MediaQuery.sizeOf(context).width < 380 ? 10 : 12)),
                selectedIndex: navigationShell.currentIndex,
                backgroundColor: Colors.transparent,
                elevation: 0,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: _goBranch,
                destinations: [
                  for (final item in _navItems)
                    NavigationDestination(
                      icon: item.label == "Entrenar"
                          ? const CircleAvatar(
                              radius: 18,
                              backgroundColor: AppTheme.primary,
                              child: Icon(Icons.play_arrow_rounded,
                                  color: AppTheme.background))
                          : Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: item.label,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Clay.canvas,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _WebStudentSidebar(
            selectedIndex: navigationShell.currentIndex,
            items: _navItems,
            displayName: displayName,
            onDestinationSelected: _goBranch,
          ),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.background,
                border: Border(
                  left: BorderSide(
                    color: theme.colorScheme.outlineVariant
                        .withValues(alpha: 0.28),
                  ),
                ),
              ),
              child: ClipRect(child: navigationShell),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _WebStudentSidebar extends StatelessWidget {
  const _WebStudentSidebar({
    required this.selectedIndex,
    required this.items,
    required this.displayName,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final List<_NavItemData> items;
  final String displayName;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
        color: AppTheme.background,
        child: SizedBox(
            width: 216,
            child: SafeArea(
                child: ListView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 24),
                    children: [
                  const CalistryMark(),
                  const SizedBox(height: 32),
                  for (final (i, item) in items.indexed)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                            selected: i == selectedIndex,
                            selectedTileColor:
                                Theme.of(context).colorScheme.primaryContainer,
                            selectedColor: AppTheme.primary,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            leading: Icon(i == selectedIndex
                                ? item.selectedIcon
                                : item.icon),
                            title: Text(item.label),
                            onTap: () => onDestinationSelected(i))),
                  Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall))
                ]))));
  }
}
