import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/attendance_repository.dart';
import 'package:wastech_field/repository/site_repository.dart';
import 'package:wastech_field/services/location_service.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/widgets/common.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _repo = AttendanceRepository();
  late final ListRefreshBinding _binding;
  List<AttendanceRecord> _rows = [];
  final Map<String, String> _addresses = {};
  bool _loading = true;
  DateTime? _start;
  DateTime? _end;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _binding = ListRefreshBinding(context, _load);
    _load();
  }

  @override
  void dispose() {
    _binding.dispose();
    super.dispose();
  }

  String _coordKey(double? lat, double? lng) {
    if (lat == null || lng == null) return '';
    return '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';
  }

  Future<void> _load() async {
    final gen = ++_gen;
    final user = context.read<SessionController>().user;
    if (user == null) return;
    final rows = await _repo.forUser(
      user.id,
      start: _start == null ? null : AppDates.day(_start!),
      end: _end == null ? null : AppDates.day(_end!),
    );
    final sites = await SiteRepository().all();
    if (!mounted || gen != _gen) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
    await _resolveAddresses(rows, sites, gen);
  }

  Future<void> _resolveAddresses(
    List<AttendanceRecord> rows,
    List<Site> sites,
    int gen,
  ) async {
    final needed = <(double, double)>{};
    for (final row in rows) {
      if (row.timeInLat != null && row.timeInLong != null) {
        needed.add((row.timeInLat!, row.timeInLong!));
      }
      if (row.timeOutLat != null && row.timeOutLong != null) {
        needed.add((row.timeOutLat!, row.timeOutLong!));
      }
    }
    final next = Map<String, String>.from(_addresses);
    for (final point in needed) {
      final key = _coordKey(point.$1, point.$2);
      if (key.isEmpty || next.containsKey(key)) continue;
      final address = await LocationService.addressFor(
        latitude: point.$1,
        longitude: point.$2,
        sites: sites,
      );
      next[key] = address;
    }
    if (!mounted || gen != _gen) return;
    setState(() => _addresses.addAll(next));
  }

  String _address(double? lat, double? lng) {
    final key = _coordKey(lat, lng);
    if (key.isEmpty) return 'Location not available';
    return _addresses[key] ?? 'Finding address…';
  }

  Future<void> _pickDateFilter() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _start != null && _end != null
          ? DateTimeRange(start: _start!, end: _end!)
          : DateTimeRange(
              start: AppDates.dateOnly(now),
              end: AppDates.dateOnly(now),
            ),
      helpText: 'Filter by date',
      saveText: 'Apply',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = AppDates.dateOnly(picked.start);
      _end = AppDates.dateOnly(picked.end);
      _loading = true;
    });
    await _load();
  }

  void _clearDateFilter() {
    if (_start == null && _end == null) return;
    setState(() {
      _start = null;
      _end = null;
      _loading = true;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final active = _start != null || _end != null;
    final filterLabel = DateFilterBar.summary(_start, _end);

    return ColoredBox(
      color: AppColors.canvas,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Your punch history',
                  style: styles.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                Material(
                  color: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _pickDateFilter,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? AppColors.primary : AppColors.line,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: active ? AppColors.primary : AppColors.muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              filterLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: styles.labelLarge?.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (active)
                            IconButton(
                              tooltip: 'Clear dates',
                              onPressed: _clearDateFilter,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          else
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Icon(
                                Icons.expand_more_rounded,
                                size: 20,
                                color: AppColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                ? NoData(
                    message: _start == null && _end == null
                        ? 'No punches yet'
                        : 'No punches in this date range. Clear the filter or pick a wider range.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: _rows.length,
                    itemBuilder: (context, index) => _dayCard(_rows[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _dayCard(AttendanceRecord row) {
    final styles = Theme.of(context).textTheme;
    final onDuty = row.timeOut == null || row.timeOut!.isEmpty;
    final inPath = existingFile(row.timeInImage)?.path ?? row.timeInImage;
    final outPath = existingFile(row.timeOutImage)?.path ?? row.timeOutImage;
    final statusColor = onDuty ? AppColors.primary : AppColors.pass;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppDates.friendly(AppDates.parseDay(row.date)),
                          style: styles.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppDates.weekday(row.date),
                          style: styles.bodyMedium?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      onDuty ? 'On duty' : 'Done',
                      style: styles.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _PunchCard(
                title: 'Punch In',
                time: row.timeIn,
                address: _address(row.timeInLat, row.timeInLong),
                photoPath: inPath,
                accent: AppColors.pass,
              ),
              const SizedBox(height: 10),
              _PunchCard(
                title: 'Punch Out',
                time: onDuty ? null : row.timeOut,
                placeholderTime: 'Still on duty',
                address: onDuty
                    ? null
                    : _address(row.timeOutLat, row.timeOutLong),
                photoPath: onDuty ? null : outPath,
                accent: AppColors.pending,
                muted: onDuty,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PunchCard extends StatelessWidget {
  const _PunchCard({
    required this.title,
    required this.time,
    required this.address,
    required this.photoPath,
    required this.accent,
    this.placeholderTime,
    this.muted = false,
  });

  final String title;
  final String? time;
  final String? placeholderTime;
  final String? address;
  final String? photoPath;
  final Color accent;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final timeLabel = time ?? placeholderTime ?? '—';
    final hasPhoto = photoPath != null && photoPath!.isNotEmpty;

    return Opacity(
      opacity: muted ? 0.72 : 1,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: styles.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Text(
                      timeLabel,
                      style: styles.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: time == null ? AppColors.muted : AppColors.ink,
                      ),
                    ),
                  ),
                  if (address != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.place_outlined,
                            size: 16,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            address!,
                            style: styles.bodyMedium?.copyWith(
                              color: AppColors.ink,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (hasPhoto) ...[
              const SizedBox(width: 12),
              _SquareThumb(label: title, path: photoPath),
            ],
          ],
        ),
      ),
    );
  }
}

class _SquareThumb extends StatelessWidget {
  const _SquareThumb({required this.label, required this.path});

  final String label;
  final String? path;

  static const _size = 72.0;

  @override
  Widget build(BuildContext context) {
    final file = existingFile(path);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: file == null
            ? null
            : () => showPhotoPreview(context, path: path, label: label),
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            color: AppColors.selection,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                file != null
                    ? Image.file(
                        file,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        width: _size,
                        height: _size,
                      )
                    : Image.asset(
                        'assets/images/placeholder.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        width: _size,
                        height: _size,
                      ),
                if (file != null)
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Icon(
                        Icons.fullscreen_rounded,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
