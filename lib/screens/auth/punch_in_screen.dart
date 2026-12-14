import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/attendance_repository.dart';
import 'package:wastech_field/repository/site_repository.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/screens/shell_for.dart';
import 'package:wastech_field/services/location_service.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/toast.dart';

/// Entry screen: select employee → see shift → punch in with visible time.
class PunchInScreen extends StatefulWidget {
  const PunchInScreen({super.key});

  @override
  State<PunchInScreen> createState() => _PunchInScreenState();
}

class _PunchInScreenState extends State<PunchInScreen>
    with WidgetsBindingObserver {
  _DemoAccount? _account;
  String? _punchedAt;
  LocationFix? _fix;
  String? _address;
  bool _loadingAddress = false;
  bool _busy = false;
  AppUser? _user;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ask for location as soon as Punch In opens — real device GPS.
    _refreshLocation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _fix?.available != true &&
        !_loadingAddress) {
      _refreshLocation();
    }
  }

  String get _greetingName {
    final fromUser = _user?.name.trim() ?? '';
    if (fromUser.isNotEmpty) {
      return fromUser.split(RegExp(r'\s+')).first;
    }
    final fromAccount = _account?.name.trim() ?? '';
    if (fromAccount.isEmpty) return '';
    return fromAccount.split(RegExp(r'\s+')).first;
  }

  String get _locationBody {
    if (_loadingAddress) return 'Getting your address…';
    if (_address != null && _address!.trim().isNotEmpty) return _address!;
    final fix = _fix;
    if (fix != null) return fix.guidanceMessage;
    return 'Waiting for location…';
  }

  bool get _locationOk => _fix?.available == true;

  void _selectAccount(_DemoAccount account) {
    setState(() {
      _account = account;
      _punchedAt = null;
      _user = null;
    });
  }

  Future<void> _refreshLocation() async {
    if (_loadingAddress) return;
    setState(() => _loadingAddress = true);
    try {
      final sites = await SiteRepository().all();
      final (fix, address) = await LocationService.captureWithAddress(sites);
      if (!mounted) return;
      setState(() {
        _fix = fix;
        _address = address;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fix = LocationFix.unavailable(
          at: DateTime.now(),
          failure: LocationFailure.unavailable,
        );
        _address = _fix!.guidanceMessage;
      });
    } finally {
      if (mounted) setState(() => _loadingAddress = false);
    }
  }

  Future<void> _onLocationAction() async {
    final fix = _fix;
    if (fix?.needsAppSettings == true) {
      await LocationService.openPermissionSettings();
      return;
    }
    if (fix?.needsLocationSettings == true) {
      await LocationService.openDeviceLocationSettings();
      return;
    }
    await _refreshLocation();
  }

  Future<void> _punchIn() async {
    final account = _account;
    if (account == null) {
      showToast(context, 'Choose who is punching in');
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final user = await UserRepository().login(
        account.username,
        account.password,
      );
      if (!mounted) return;
      if (user == null) {
        showToast(context, 'Could not punch in');
        return;
      }

      // Fresh GPS + permission check at punch time (real device coords).
      final sites = await SiteRepository().all();
      final (fix, address) = await LocationService.captureWithAddress(sites);
      if (!mounted) return;
      setState(() {
        _fix = fix;
        _address = address;
      });
      if (!fix.available) {
        showToast(context, fix.guidanceMessage);
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Location required'),
            content: Text(fix.guidanceMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
              if (fix.needsAppSettings)
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    LocationService.openPermissionSettings();
                  },
                  child: const Text('Open Settings'),
                )
              else if (fix.needsLocationSettings)
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    LocationService.openDeviceLocationSettings();
                  },
                  child: const Text('Turn on Location'),
                ),
            ],
          ),
        );
        return;
      }

      final session = context.read<SessionController>();
      await session.setUser(user);
      if (!mounted) return;
      await session.refreshAttendance();
      if (!mounted) return;

      final now = fix.capturedAt;
      final timeLabel = fix.timeLabel;

      if (session.todayOpen == null) {
        await AttendanceRepository().insert(
          AttendanceRecord(
            userId: user.id,
            date: AppDates.day(now),
            timeIn: timeLabel,
            timeInLat: fix.latitude,
            timeInLong: fix.longitude,
            status: 'Present',
          ),
        );
        if (!mounted) return;
        await session.refreshAttendance();
        if (mounted) bumpLists(context);
      }

      final punched = session.todayOpen?.timeIn ?? timeLabel;
      if (!mounted) return;
      setState(() {
        _user = user;
        _punchedAt = punched;
      });
      showToast(context, 'Punched in at $punched');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _continue() {
    final user = _user ?? context.read<SessionController>().user;
    if (user == null) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => shellFor(user)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final name = _greetingName;
    final punched = _punchedAt != null;
    final styles = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 24 + bottom),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, constraints.maxHeight - 48 - bottom),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Clean punch-in header
                        Text(
                          'Punch In',
                          style: styles.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppDates.friendly(DateTime.now()),
                          style: styles.labelLarge?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (name.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            name,
                            style: styles.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        // Punch-in time
                        _InfoCard(
                          icon: punched
                              ? Icons.check_circle_rounded
                              : Icons.fingerprint_rounded,
                          iconColor:
                              punched ? AppColors.pass : AppColors.primary,
                          iconBg: punched
                              ? const Color(0xFFE7F6EE)
                              : AppColors.selection,
                          title: 'Punch In time',
                          body: punched
                              ? 'Punched in at $_punchedAt'
                              : 'Will show here after you punch in',
                          bodyColor:
                              punched ? AppColors.pass : AppColors.muted,
                          emphasize: punched,
                        ),
                        const SizedBox(height: 12),

                        // Live device location (permission + reverse geocode)
                        _InfoCard(
                          icon: _locationOk
                              ? Icons.place_rounded
                              : Icons.location_off_rounded,
                          iconColor: _locationOk
                              ? AppColors.primary
                              : const Color(0xFFB45309),
                          iconBg: _locationOk
                              ? AppColors.selection
                              : const Color(0xFFFFF4E5),
                          title: 'Location',
                          body: _locationBody,
                          bodyColor: AppColors.ink,
                          emphasize: _locationOk && !_loadingAddress,
                          actionLabel: _loadingAddress
                              ? null
                              : (_fix?.needsAppSettings == true ||
                                      _fix?.needsLocationSettings == true
                                  ? 'Open Settings'
                                  : (_locationOk ? 'Refresh' : 'Retry')),
                          onAction: _loadingAddress ? null : _onLocationAction,
                        ),

                        if (!punched) ...[
                          const SizedBox(height: 20),
                          Text(
                            'Who is punching in?',
                            style: styles.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final account in _demoAccounts) ...[
                            _AccountTile(
                              account: account,
                              selected: _account == account,
                              onTap: _busy
                                  ? null
                                  : () => _selectAccount(account),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],

                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _busy
                              ? null
                              : punched
                              ? _continue
                              : (_account == null ? null : _punchIn),
                          icon: _busy
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  punched
                                      ? Icons.arrow_forward_rounded
                                      : Icons.fingerprint_rounded,
                                ),
                          label: Text(
                            punched
                                ? 'Continue to app'
                                : _busy
                                ? 'Punching in…'
                                : 'Punch In',
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.body,
    required this.bodyColor,
    this.emphasize = false,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String body;
  final Color bodyColor;
  final bool emphasize;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: emphasize
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.line,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: styles.labelMedium?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: styles.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: bodyColor,
                    height: 1.3,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: AppColors.primary,
                    ),
                    child: Text(
                      actionLabel!,
                      style: styles.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.account,
    required this.selected,
    required this.onTap,
  });

  final _DemoAccount account;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Material(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.primary : AppColors.muted,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: styles.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      account.role,
                      style: styles.labelSmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoAccount {
  const _DemoAccount({
    required this.role,
    required this.name,
    required this.username,
    required this.password,
  });

  final String role;
  final String name;
  final String username;
  final String password;
}

const _demoAccounts = [
  _DemoAccount(
    role: 'Supervisor',
    name: 'Ravi Kumar',
    username: 'supervisor',
    password: '1234',
  ),
  _DemoAccount(
    role: 'Handler',
    name: 'Anil Reddy',
    username: 'handler3',
    password: '1234',
  ),
  _DemoAccount(
    role: 'Handler',
    name: 'Suresh Patel',
    username: 'handler1',
    password: '1234',
  ),
];
