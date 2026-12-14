import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/screens/shared/profile_screen.dart';
import 'package:wastech_field/screens/shared/sign_in_actions.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/widgets/app_drawer.dart';
import 'package:wastech_field/widgets/common.dart';

class FieldShell extends StatelessWidget {
  const FieldShell({
    super.key,
    required this.body,
    required this.fab,
    required this.tabIndex,
    required this.tabs,
    required this.onTab,
    required this.supervisor,
  });

  final Widget body;
  final Widget? fab;
  final int tabIndex;
  final List<NavigationDestination> tabs;
  final ValueChanged<int> onTab;
  final bool supervisor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isHome = tabIndex == 0;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        iconTheme: IconThemeData(color: colors.onSurface),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 8,
        leading: const DrawerButton(),
        title: isHome
            ? const _Wordmark()
            : Text(tabs[tabIndex].label, overflow: TextOverflow.ellipsis),
        actions: [
          if (isHome) const _ProfileButton() else const _ShiftButton(),
          const SizedBox(width: 12),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: colors.outlineVariant),
        ),
      ),
      drawer: AppDrawer(
        supervisor: supervisor,
        homeSelected: isHome,
        onHome: () => onTab(0),
      ),
      body: body,
      floatingActionButton: fab,
      bottomNavigationBar: Container(
        foregroundDecoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: NavigationBarTheme(
          data: theme.navigationBarTheme.copyWith(
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                color: selected ? colors.primary : colors.onSurfaceVariant,
                size: 22,
              );
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return theme.textTheme.labelMedium?.copyWith(
                color: selected ? colors.primary : colors.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0,
              );
            }),
          ),
          child: NavigationBar(
            backgroundColor: colors.surface,
            indicatorColor: colors.primaryContainer,
            elevation: 0,
            height: 68,
            animationDuration: const Duration(milliseconds: 200),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            selectedIndex: tabIndex,
            onDestinationSelected: onTab,
            destinations: tabs,
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    const title = Text(
      'Wastech',
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(19) / 19;
        if (constraints.maxWidth < 168 * textScale) return title;
        return const Row(
          children: [
            AppLogo(size: 30),
            SizedBox(width: 8),
            Flexible(child: title),
          ],
        );
      },
    );
  }
}

class _ProfileButton extends StatelessWidget {
  const _ProfileButton();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionController>().user;
    if (user == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'Open profile',
      onPressed: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
      icon: ExcludeSemantics(child: FieldAvatar(user: user)),
    );
  }
}

class _ShiftButton extends StatefulWidget {
  const _ShiftButton();

  @override
  State<_ShiftButton> createState() => _ShiftButtonState();
}

class _ShiftButtonState extends State<_ShiftButton> {
  bool _busy = false;

  Future<void> _tap(bool onDuty) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (onDuty) {
        await performSignOut(context);
      } else {
        await performSignIn(context);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onDuty = context.watch<SessionController>().isOnDuty;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = onDuty ? 'Punch Out' : 'Punch In';
    return TextButton.icon(
      onPressed: _busy ? null : () => _tap(onDuty),
      style: TextButton.styleFrom(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(0, 36),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.padded,
        textStyle: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      icon: _busy
          ? const SizedBox.square(
              dimension: 15,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.schedule_rounded, size: 16),
      label: Text(label),
    );
  }
}
