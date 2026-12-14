import 'package:flutter/material.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/inspection_repository.dart';
import 'package:wastech_field/screens/supervisor/inspection_detail_screen.dart';
import 'package:wastech_field/screens/supervisor/inspection_form_screen.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/widgets/common.dart';

class SupervisorInspectionTab extends StatefulWidget {
  const SupervisorInspectionTab({super.key, required this.onSegment});

  final ValueChanged<int> onSegment;

  @override
  State<SupervisorInspectionTab> createState() =>
      _SupervisorInspectionTabState();
}

class _SupervisorInspectionTabState extends State<SupervisorInspectionTab> {
  final _repo = InspectionRepository();
  late final ListRefreshBinding _binding;
  int _segment = 0;
  List<InspectionView> _rows = [];
  bool _loading = true;
  int _gen = 0;
  DateTime? _start;
  DateTime? _end;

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

  Future<void> _load() async {
    final gen = ++_gen;
    final rows = await _repo.list(
      status: _segment == 0 ? 'Pending' : 'Closed',
      start: _start == null ? null : AppDates.day(_start!),
      end: _end == null ? null : AppDates.day(_end!),
    );
    if (!mounted || gen != _gen) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  Future<void> _delete(InspectionView item) async {
    final ok = await confirmDelete(context, 'Delete this complaint?');
    if (!ok) return;
    await _repo.delete(item.id);
    if (mounted) bumpLists(context);
  }

  Future<void> _edit(InspectionView item) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => InspectionFormScreen(inspectionId: item.id),
      ),
    );
  }

  void _open(InspectionView item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            InspectionDetailScreen(inspectionId: item.id, employee: false),
      ),
    );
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
    return ColoredBox(
      color: AppColors.canvas,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _FilterChip(
                        label: 'Pending',
                        selected: _segment == 0,
                        onTap: () {
                          if (_segment == 0) return;
                          setState(() {
                            _segment = 0;
                            _loading = true;
                          });
                          widget.onSegment(0);
                          _load();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FilterChip(
                        label: 'Closed',
                        selected: _segment == 1,
                        onTap: () {
                          if (_segment == 1) return;
                          setState(() {
                            _segment = 1;
                            _loading = true;
                          });
                          widget.onSegment(1);
                          _load();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _AllDatesFilter(
                  start: _start,
                  end: _end,
                  onPick: _pickDateFilter,
                  onClear: _clearDateFilter,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                ? NoData(message: _emptyMessage())
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: _rows.length,
                    itemBuilder: (context, index) {
                      final item = _rows[index];
                      return _CheckCard(
                        item: item,
                        onOpen: () => _open(item),
                        onEdit: () => _edit(item),
                        onDelete: () => _delete(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _emptyMessage() {
    final filtered = _start != null || _end != null;
    final kind = _segment == 0 ? 'pending complaints' : 'closed complaints';
    if (!filtered) return 'No $kind';
    return 'No $kind in this date range. Clear the filter or choose a wider range.';
  }
}

class _AllDatesFilter extends StatelessWidget {
  const _AllDatesFilter({
    required this.start,
    required this.end,
    required this.onPick,
    required this.onClear,
  });

  final DateTime? start;
  final DateTime? end;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final active = start != null || end != null;
    final label = DateFilterBar.summary(start, end);

    return Material(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPick,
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
                  label,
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
                  onPressed: onClear,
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
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: selected ? 1.5 : 0,
      shadowColor: AppColors.primary.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 0 : 1,
            ),
            boxShadow: selected
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: selected ? Colors.white : AppColors.ink,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckCard extends StatelessWidget {
  const _CheckCard({
    required this.item,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final InspectionView item;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final closed = item.isClosed;
    final statusColor = closed ? AppColors.pass : AppColors.primary;
    final statusLabel = closed ? 'Closed' : 'Pending';
    final when =
        '${AppDates.friendly(AppDates.parseDay(item.inspectionDate))} · ${item.inspectionTime}';
    final team = [
      item.driverName,
      item.handler1Name,
      if (item.handler2Name != null) item.handler2Name!,
      if (item.handler3Name != null) item.handler3Name!,
    ].where((name) => name.trim().isNotEmpty).join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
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
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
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
                        color: closed
                            ? const Color(0xFFE7F6EE)
                            : AppColors.selection,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        closed
                            ? Icons.check_rounded
                            : Icons.fact_check_rounded,
                        color: closed ? AppColors.pass : AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: styles.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            when,
                            style: styles.labelSmall?.copyWith(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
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
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.delete_outline_rounded,
                          size: 14,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Bin ${item.binNo}',
                          style: styles.labelSmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (team.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.groups_outlined,
                        size: 14,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          team,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: styles.labelSmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (item.instructions != null &&
                    item.instructions!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    item.instructions!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: styles.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ],
                const SizedBox(height: 8),
                const Divider(height: 1, color: AppColors.line),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (!closed) ...[
                      TextButton(
                        onPressed: onEdit,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Edit'),
                      ),
                      TextButton(
                        onPressed: onDelete,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Delete'),
                      ),
                    ],
                    TextButton.icon(
                      onPressed: onOpen,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: Icon(
                        closed
                            ? Icons.visibility_rounded
                            : Icons.task_alt_rounded,
                        size: 18,
                      ),
                      label: Text(closed ? 'View' : 'Open'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
