import 'package:flutter/material.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/route_repository.dart';
import 'package:wastech_field/repository/task_repository.dart';
import 'package:wastech_field/repository/weight_repository.dart';
import 'package:wastech_field/screens/shared/finish_dummy_routes.dart';
import 'package:wastech_field/screens/shared/route_bins_screen.dart';
import 'package:wastech_field/screens/supervisor/task_form_screen.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/route_bin_slots.dart';
import 'package:wastech_field/utils/weight_entry_lookup.dart';
import 'package:wastech_field/utils/duty.dart';
import 'package:wastech_field/utils/shift_timing.dart';
import 'package:wastech_field/widgets/common.dart';

class SupervisorRouteTab extends StatefulWidget {
  const SupervisorRouteTab({super.key, required this.onSegment});

  final ValueChanged<int> onSegment;

  @override
  State<SupervisorRouteTab> createState() => _SupervisorRouteTabState();
}

class _SupervisorRouteTabState extends State<SupervisorRouteTab> {
  final _repo = TaskRepository();
  final _weights = WeightRepository();
  final _routes = RouteRepository();
  late final ListRefreshBinding _binding;
  int _segment = 0;
  List<TaskView> _rows = [];
  Map<int, List<WeightEntry>> _saved = {};
  Map<int, List<RouteStopView>> _stopsByRoute = {};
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
    final all = await _repo.list(
      start: _start == null ? null : AppDates.day(_start!),
      end: _end == null ? null : AppDates.day(_end!),
    );
    final saved = await _weights.forTasks(all.map((task) => task.id).toList());
    final routeIds = all.map((task) => task.routeId).toSet();
    final stopsByRoute = <int, List<RouteStopView>>{};
    for (final routeId in routeIds) {
      stopsByRoute[routeId] = await _routes.stopsFor(routeId);
    }
    final rows = all.where((task) {
      final complete = isRouteFullyCollected(
        stops: stopsByRoute[task.routeId] ?? const [],
        weights: saved[task.id] ?? const [],
        taskId: task.id,
      );
      return _segment == 1 ? complete : !complete;
    }).toList();
    if (!mounted || gen != _gen) return;
    setState(() {
      _rows = rows;
      _saved = saved;
      _stopsByRoute = stopsByRoute;
      _loading = false;
    });
  }

  Future<void> _edit(TaskView task) async {
    if (!await requireSignedIn(context) || !mounted) return;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TaskFormScreen(taskId: task.id)),
    );
    if (mounted) _load();
  }

  Future<void> _delete(TaskView task) async {
    final ok = await confirmDelete(context, 'Delete this route?');
    if (!ok) return;
    await _repo.delete(task.id);
    if (mounted) bumpLists(context);
  }

  void _openRouteBins(TaskView task, {required bool allowCollect}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RouteBinsScreen(taskId: task.id, allowCollect: allowCollect),
      ),
    ).then((_) {
      if (mounted) _load();
    });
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
                        label: 'To do',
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
                        label: 'Finished',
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
                : _rows.isEmpty && !_showDec13FinishDummy()
                ? NoData(message: _emptyMessage())
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: _rows.length + _finishDummyCount(),
                    itemBuilder: (context, index) {
                      if (index < _finishDummyCount()) {
                        return FinishDummyCard(route: dec13FinishDummies[index]);
                      }
                      final task = _rows[index - _finishDummyCount()];
                      final weights = _saved[task.id] ?? const <WeightEntry>[];
                      final stops =
                          _stopsByRoute[task.routeId] ?? const <RouteStopView>[];
                      final complete = isRouteFullyCollected(
                        stops: stops,
                        weights: weights,
                        taskId: task.id,
                      );
                      return _SupervisorRouteCard(
                        task: task,
                        weights: weights,
                        stops: stops,
                        finished: _segment == 1,
                        onOpen: () =>
                            _openRouteBins(task, allowCollect: !complete),
                        onEdit: () => _edit(task),
                        onDelete: () => _delete(task),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  int _finishDummyCount() => _showDec13FinishDummy() ? dec13FinishDummies.length : 0;

  bool _showDec13FinishDummy() {
    if (_segment != 1) return false;
    if (_rows.any((task) => task.taskDate == '2026-12-13')) return false;
    if (_start == null && _end == null) return true;
    const day = '2026-12-13';
    if (_start != null && day.compareTo(AppDates.day(_start!)) < 0) return false;
    if (_end != null && day.compareTo(AppDates.day(_end!)) > 0) return false;
    return true;
  }

  String _emptyMessage() {
    final filtered = _start != null || _end != null;
    final kind = _segment == 0 ? 'routes to do' : 'finished routes';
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
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          decoration: BoxDecoration(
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

class _SupervisorRouteCard extends StatefulWidget {
  const _SupervisorRouteCard({
    required this.task,
    required this.weights,
    required this.stops,
    required this.finished,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final TaskView task;
  final List<WeightEntry> weights;
  final List<RouteStopView> stops;
  final bool finished;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_SupervisorRouteCard> createState() => _SupervisorRouteCardState();
}

class _SupervisorRouteCardState extends State<_SupervisorRouteCard> {
  bool _binsExpanded = false;

  static String _shiftLine(TaskView task) {
    if (task.beans.isNotEmpty) {
      final start = task.beans.first.windowStart;
      final end = task.beans.first.windowEnd;
      if (start != null &&
          start.isNotEmpty &&
          end != null &&
          end.isNotEmpty) {
        return '$start – $end';
      }
    }
    final duty = DutyShifts.byLabel(task.routeShift);
    if (DutyShifts.all.any((shift) => shift.label == duty.label)) {
      return duty.timingLine;
    }
    return ShiftTiming.fromAssigned(task.routeShift).line;
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final progress = routeBinProgress(
      stops: widget.stops,
      weights: widget.weights,
      taskId: widget.task.id,
    );
    final allBinsWeighed = progress.total > 0 && progress.done == progress.total;
    final doneCount = progress.done;
    final total = widget.stops.length;
    final done = allBinsWeighed;
    final handlers = [
      widget.task.handler1Name,
      if (widget.task.handler2Name != null) widget.task.handler2Name!,
      if (widget.task.handler3Name != null) widget.task.handler3Name!,
    ].where((name) => name.trim().isNotEmpty).join(', ');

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
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: widget.onOpen,
                          borderRadius: BorderRadius.circular(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: done
                                      ? const Color(0xFFE7F6EE)
                                      : AppColors.selection,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  done
                                      ? Icons.check_rounded
                                      : Icons.local_shipping_rounded,
                                  color:
                                      done ? AppColors.pass : AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.task.routeName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: styles.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        height: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      AppDates.friendly(
                                        AppDates.parseDay(widget.task.taskDate),
                                      ),
                                      style: styles.labelSmall?.copyWith(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (total > 0) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, right: 2),
                        child: Text(
                          '$doneCount out of $total',
                          style: styles.labelSmall?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: _binsExpanded ? 'Hide bins' : 'Show bins',
                        onPressed: () =>
                            setState(() => _binsExpanded = !_binsExpanded),
                        icon: Icon(
                          _binsExpanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
                if (handlers.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 14,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          handlers,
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
                if (widget.task.routeShift.isNotEmpty ||
                    widget.task.beans.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          _shiftLine(widget.task),
                          style: styles.labelSmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                RouteCardNotesBlock(task: widget.task),
                if (total > 0 && _binsExpanded) ...[
                  const SizedBox(height: 8),
                  _RouteBinsBlock(
                    stops: widget.stops,
                    slotLabels: RouteBinSlots.forTask(
                      widget.task,
                      widget.stops.length,
                    ),
                  ),
                ],
                if (widget.finished) ...[
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: AppColors.line),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: widget.onOpen,
                      icon: const Icon(Icons.info_outline_rounded, size: 18),
                      label: const Text('View'),
                    ),
                  ),
                ] else if (!done) ...[
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: AppColors.line),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 0,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.end,
                    children: [
                      TextButton(
                        onPressed: widget.onDelete,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Delete'),
                      ),
                      TextButton.icon(
                        onPressed: widget.onEdit,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ),
    );
  }
}

/// Bins for this route only — from route_stops / catalog seed mapping.
class _RouteBinsBlock extends StatelessWidget {
  const _RouteBinsBlock({
    required this.stops,
    required this.slotLabels,
  });

  final List<RouteStopView> stops;
  final List<String> slotLabels;

  String _slotFor(int index) {
    if (index < 0 || index >= slotLabels.length) return '';
    return slotLabels[index];
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Column(
      children: [
        for (var i = 0; i < stops.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                Text(
                  '${i + 1}.',
                  style: styles.labelMedium?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stops[i].placeName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: styles.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (_slotFor(i).trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          _slotFor(i).trim(),
                          style: styles.bodySmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
