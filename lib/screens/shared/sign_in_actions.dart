import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/attendance_repository.dart';
import 'package:wastech_field/repository/site_repository.dart';
import 'package:wastech_field/services/location_service.dart';
import 'package:wastech_field/services/photo_store.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/toast.dart';

Future<void> performSignIn(BuildContext context) async {
  final session = context.read<SessionController>();
  final user = session.user;
  if (user == null) return;

  _showBusy(context, 'Getting location...');
  final sites = await SiteRepository().all();
  final (location, address) = await LocationService.captureWithAddress(sites);
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();

  // Punch-in requires a live GPS fix — never continue without it.
  if (!location.available) {
    await _promptEnableLocation(context, location);
    return;
  }

  final confirmed = await _showAttendanceSheet(
    context,
    title: 'Punch In',
    actionLabel: 'Continue',
    location: location,
    address: address,
    requireLocation: true,
  );
  if (confirmed != true || !context.mounted) return;

  var shot = await PhotoStore.pick(ImageSource.camera);
  if (!context.mounted) return;
  if (shot.unavailable) {
    showToast(context, 'Camera unavailable. Choose a photo.');
    shot = await PhotoStore.pick(ImageSource.gallery);
  }
  if (!context.mounted) return;
  final path = shot.path;
  if (path == null) {
    showToast(context, 'Photo is required');
    return;
  }

  await AttendanceRepository().insert(
    AttendanceRecord(
      userId: user.id,
      date: AppDates.day(location.capturedAt),
      timeIn: location.timeLabel,
      timeInLat: location.latitude,
      timeInLong: location.longitude,
      timeInImage: path,
      status: 'Present',
    ),
  );
  await session.refreshAttendance();
  if (context.mounted) {
    bumpLists(context);
    showToast(context, 'Punched in · $address');
  }
}

Future<void> performSignOut(BuildContext context) async {
  final session = context.read<SessionController>();
  await session.refreshAttendance();
  final open = session.todayOpen;
  if (open?.id == null || !context.mounted) return;

  _showBusy(context, 'Getting location...');
  final sites = await SiteRepository().all();
  final (location, address) = await LocationService.captureWithAddress(sites);
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();

  final confirmed = await _showAttendanceSheet(
    context,
    title: 'Punch Out',
    actionLabel: 'Punch Out',
    location: location,
    address: address,
    startedAt: open!.timeIn,
  );
  if (confirmed != true || !context.mounted) return;

  final addPhoto = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Punch Out photo'),
      content: const Text('Add an optional photo?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Skip'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Camera'),
        ),
      ],
    ),
  );
  String? path;
  if (addPhoto == true) {
    final shot = await PhotoStore.pick(ImageSource.camera);
    path = shot.path;
  }
  if (!context.mounted) return;
  await AttendanceRepository().signOut(
    id: open.id!,
    timeOut: location.timeLabel,
    image: path,
    latitude: location.available ? location.latitude : 0,
    longitude: location.available ? location.longitude : 0,
  );
  await session.refreshAttendance();
  if (context.mounted) {
    bumpLists(context);
    showToast(context, 'Punched out · ${location.timeLabel}');
  }
}

void _showBusy(BuildContext context, String message) {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 12),
                Text(message),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _promptEnableLocation(
  BuildContext context,
  LocationFix location,
) async {
  showToast(context, location.guidanceMessage);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Location required'),
      content: Text(location.guidanceMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
        if (location.needsAppSettings)
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              LocationService.openPermissionSettings();
            },
            child: const Text('Open Settings'),
          )
        else if (location.needsLocationSettings)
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
}

Future<bool?> _showAttendanceSheet(
  BuildContext context, {
  required String title,
  required String actionLabel,
  required LocationFix location,
  required String address,
  String? startedAt,
  bool requireLocation = false,
}) {
  final canContinue = !requireLocation || location.available;
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final styles = Theme.of(ctx).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: styles.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                requireLocation
                    ? 'Live location is required to punch in.'
                    : 'Check time and place, then continue.',
                style: styles.bodyMedium?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.selection,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        location.available
                            ? Icons.place_rounded
                            : Icons.location_off_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Place',
                            style: styles.labelMedium?.copyWith(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            address,
                            style: styles.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            location.statusLine,
                            style: styles.bodyMedium?.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _AttendanceFact(
                icon: Icons.schedule_rounded,
                label: 'Time',
                value: location.timeLabel,
                detail: location.dateLabel,
              ),
              if (startedAt != null)
                _AttendanceFact(
                  icon: Icons.login_rounded,
                  label: 'Punched in',
                  value: startedAt,
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: canContinue
                          ? () => Navigator.pop(ctx, true)
                          : null,
                      child: Text(actionLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _AttendanceFact extends StatelessWidget {
  const _AttendanceFact({
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.selection,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: styles.labelMedium?.copyWith(color: AppColors.muted),
                ),
                Text(
                  value,
                  style: styles.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detail != null)
                  Text(
                    detail!,
                    style: styles.bodySmall?.copyWith(color: AppColors.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
