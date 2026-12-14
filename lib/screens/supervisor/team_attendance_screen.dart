import 'package:flutter/material.dart';
import 'package:wastech_field/repository/attendance_repository.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/widgets/common.dart';

/// Supervisor Attendance tab: every handler's punch-in / punch-out for a day.
class TeamAttendanceScreen extends StatefulWidget {
  const TeamAttendanceScreen({super.key});

  @override
  State<TeamAttendanceScreen> createState() => _TeamAttendanceScreenState();
}

class _TeamAttendanceScreenState extends State<TeamAttendanceScreen> {
  final _repo = AttendanceRepository();
  final _nameSearch = TextEditingController();
  late final ListRefreshBinding _binding;
  DateTime _day = AppDates.dateOnly(DateTime.now());
  List<TeamAttendanceRow> _rows = [];
  bool _loading = true;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _binding = ListRefreshBinding(context, _load);
    _nameSearch.addListener(() {
      if (mounted) setState(() {});
    });
    _load();
  }

  @override
  void dispose() {
    _binding.dispose();
    _nameSearch.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final gen = ++_gen;
    final rows = await _repo.teamForDate(AppDates.day(_day));
    if (!mounted || gen != _gen) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  List<TeamAttendanceRow> get _filtered {
    final query = _nameSearch.text.trim().toLowerCase();
    if (query.isEmpty) return _rows;
    return [
      for (final row in _rows)
        if (row.user.name.toLowerCase().contains(query) ||
            row.user.employeeCode.toLowerCase().contains(query) ||
            row.user.username.toLowerCase().contains(query) ||
            row.user.designation.toLowerCase().contains(query))
          row,
    ];
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 1, 12, 31),
      initialDate: _day,
      helpText: 'Attendance date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _day = AppDates.dateOnly(picked);
      _loading = true;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final visible = _filtered;
    final punched = visible.where((row) => row.attendance != null).length;

    return ColoredBox(
      color: AppColors.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Team attendance',
                  style: styles.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'All handlers — search by name and filter by date.',
                  style: styles.bodySmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameSearch,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Search by name',
                    hintText: 'Handler name',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _nameSearch.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () => _nameSearch.clear(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _pickDay,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Date',
                                  style: styles.labelSmall?.copyWith(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AppDates.friendly(_day),
                                  style: styles.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _loading
                                ? '…'
                                : '$punched / ${visible.length} in',
                            style: styles.labelMedium?.copyWith(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.expand_more_rounded,
                            color: AppColors.muted,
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
                : visible.isEmpty
                ? NoData(
                    message: _rows.isEmpty
                        ? 'No handlers in the system.'
                        : 'No handlers match this name for ${AppDates.friendly(_day)}.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: visible.length,
                    itemBuilder: (context, index) => _HandlerAttendanceCard(
                      row: visible[index],
                      dayLabel: AppDates.friendly(_day),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _HandlerAttendanceCard extends StatelessWidget {
  const _HandlerAttendanceCard({
    required this.row,
    required this.dayLabel,
  });

  final TeamAttendanceRow row;
  final String dayLabel;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final attendance = row.attendance;
    final punched = attendance != null;
    final onDuty = punched &&
        (attendance.timeOut == null || attendance.timeOut!.isEmpty);
    final statusColor = !punched
        ? AppColors.muted
        : onDuty
        ? AppColors.primary
        : AppColors.pass;
    final statusLabel = !punched
        ? 'Not punched in'
        : onDuty
        ? 'On duty'
        : 'Punched out';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.selection,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.user.name,
                        style: styles.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        row.user.designation.isNotEmpty
                            ? row.user.designation
                            : row.user.role,
                        style: styles.labelSmall?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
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
                    statusLabel,
                    style: styles.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _Fact(label: 'Date', value: dayLabel),
            const SizedBox(height: 4),
            _Fact(
              label: 'Punch in',
              value: punched ? attendance.timeIn : '—',
            ),
            const SizedBox(height: 4),
            _Fact(
              label: 'Punch out',
              value: !punched
                  ? '—'
                  : onDuty
                  ? 'Still on duty'
                  : attendance.timeOut!,
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: styles.labelMedium?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: styles.bodyMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
