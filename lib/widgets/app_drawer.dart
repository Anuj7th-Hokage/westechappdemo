import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/screens/auth/login_screen.dart';
import 'package:wastech_field/screens/shared/profile_screen.dart';
import 'package:wastech_field/screens/supervisor/my_staff_screen.dart';
import 'package:wastech_field/screens/supervisor/offline_bins_screen.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/widgets/common.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.supervisor,
    required this.homeSelected,
    required this.onHome,
  });

  final bool supervisor;
  final bool homeSelected;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionController>().user;
    final colors = Theme.of(context).colorScheme;
    return Drawer(
      backgroundColor: colors.surface,
      child: SafeArea(
        child: ListTileTheme(
          data: ListTileThemeData(
            iconColor: colors.onSurfaceVariant,
            textColor: colors.onSurface,
            selectedColor: colors.primary,
            selectedTileColor: colors.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                  children: [
                    if (user != null) ...[
                      _AccountHeader(user: user),
                      const SizedBox(height: 12),
                    ],
                    ListTile(
                      leading: Icon(
                        homeSelected
                            ? Icons.home_rounded
                            : Icons.home_outlined,
                      ),
                      title: const Text('Home'),
                      selected: homeSelected,
                      onTap: () {
                        Navigator.pop(context);
                        onHome();
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.person_outline_rounded),
                      title: const Text('Profile'),
                      onTap: () => _open(context, const ProfileScreen()),
                    ),
                    if (supervisor) ...[
                      ListTile(
                        leading: const Icon(Icons.groups_outlined),
                        title: const Text('My staff'),
                        onTap: () => _open(context, const MyStaffScreen()),
                      ),
                      ListTile(
                        leading: const Icon(Icons.sensors_off_outlined),
                        title: const Text('Offline bins'),
                        onTap: () =>
                            _open(context, const OfflineBinsScreen()),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1, indent: 12, endIndent: 12),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Punch Out'),
                  onTap: () => _logout(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final session = context.read<SessionController>();
    final navigator = Navigator.of(context);
    navigator.pop();
    await session.logout();
    if (!navigator.mounted) return;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _open(BuildContext context, Widget page) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: FieldAvatar(user: user, radius: 24)),
          const SizedBox(height: 12),
          Text(
            user.name,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            user.designation,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Employee ID ${user.employeeCode}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class FieldAvatar extends StatelessWidget {
  const FieldAvatar({super.key, required this.user, this.radius = 17});

  final AppUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final photo = existingFile(user.photoPath);
    final words = user.name.trim().split(RegExp(r'\s+'));
    final first = words.first.characters.firstOrNull ?? '';
    final last = words.length > 1 ? words.last.characters.first : '';
    final initials = '$first$last'.toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      foregroundImage: photo == null ? null : FileImage(photo),
      child: initials.isEmpty
          ? Icon(Icons.person_outline_rounded, size: radius)
          : Padding(
              padding: EdgeInsets.all(radius * 0.25),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  initials,
                  style: TextStyle(
                    fontSize: radius * 0.75,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
    );
  }
}
