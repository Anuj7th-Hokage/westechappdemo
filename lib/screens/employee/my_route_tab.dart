import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/route_repository.dart';
import 'package:wastech_field/repository/task_repository.dart';
import 'package:wastech_field/repository/weight_repository.dart';
import 'package:wastech_field/screens/shared/finish_dummy_routes.dart';
import 'package:wastech_field/screens/shared/route_bins_screen.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/route_bin_slots.dart';
import 'package:wastech_field/utils/weight_entry_lookup.dart';
import 'package:wastech_field/widgets/common.dart';

/// Supervisor-selected shift window from task_streams (not routes.shift).
String assignedWindowLabel(TaskView task) => task.assignedWindow;

class MyRouteTab extends StatefulWidget {
  const MyRouteTab({super.key});

  @override
  State<MyRouteTab> createState() => _MyRouteTabState();
}

class _MyRouteTabState extends State<MyRouteTab> {
  final _tasks = TaskRepository();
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
    final user = context.read<SessionController>().user;
    if (user == null) return;
    final all = await _tasks.list(
      employeeId: user.id,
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
                // 1) To do / Finished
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
                          _load();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 2) Simple All Dates filter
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

          // 3) Route / bean task cards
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
                      if (_segment == 1) {
                        return _FinishedTaskCard(
                          task: task,
                          weights: weights,
                          stops: stops,
                          onOpen: () =>
                              _openRouteBins(task, allowCollect: false),
                          onInfo: () =>
                              _openRouteBins(task, allowCollect: false),
                        );
                      }
                      return _TaskCard(
                        task: task,
                        weights: weights,
                        stops: stops,
                        onOpen: () => _openRouteBins(
                          task,
                          allowCollect: !complete,
                        ),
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

class _FinishedTaskCard extends StatefulWidget {
  const _FinishedTaskCard({
    required this.task,
    required this.weights,
    required this.stops,
    required this.onOpen,
    required this.onInfo,
  });

  final TaskView task;
  final List<WeightEntry> weights;
  final List<RouteStopView> stops;
  final VoidCallback onOpen;
  final VoidCallback onInfo;

  @override
  State<_FinishedTaskCard> createState() => _FinishedTaskCardState();
}

class _FinishedTaskCardState extends State<_FinishedTaskCard> {
  bool _binsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final progress = routeBinProgress(
      stops: widget.stops,
      weights: widget.weights,
      taskId: widget.task.id,
    );
    final window = assignedWindowLabel(widget.task);
    final doneCount = progress.done;
    final total = widget.stops.length;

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
                                  color: const Color(0xFFE7F6EE),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.pass,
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
                    IconButton(
                      tooltip: 'Full details',
                      onPressed: widget.onInfo,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                if (window.isNotEmpty) ...[
                  const SizedBox(height: 8),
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
                          window,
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
                    slotLabels: RouteBinSlots.forTask(widget.task, widget.stops.length),
                  ),
                ],
                const SizedBox(height: 8),
                const Divider(height: 1, color: AppColors.line),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: widget.onInfo,
                    icon: const Icon(Icons.info_outline_rounded, size: 18),
                    label: const Text('View'),
                  ),
                ),
              ],
            ),
          ),
      ),
    );
  }
}

class _TaskCard extends StatefulWidget {
  const _TaskCard({
    required this.task,
    required this.weights,
    required this.stops,
    required this.onOpen,
  });

  final TaskView task;
  final List<WeightEntry> weights;
  final List<RouteStopView> stops;
  final VoidCallback onOpen;

  @override
  State<_TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<_TaskCard> {
  bool _binsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final progress = routeBinProgress(
      stops: widget.stops,
      weights: widget.weights,
      taskId: widget.task.id,
    );
    final allBinsWeighed = progress.total > 0 && progress.done == progress.total;
    final window = assignedWindowLabel(widget.task);
    final doneCount = progress.done;
    final total = widget.stops.length;
    final done = allBinsWeighed;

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
                if (window.isNotEmpty) ...[
                  const SizedBox(height: 8),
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
                          window,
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
                    slotLabels: RouteBinSlots.forTask(widget.task, widget.stops.length),
                  ),
                ],
                if (!done) ...[
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: AppColors.line),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: widget.onOpen,
                      icon: const Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 18,
                      ),
                      label: const Text('Collect'),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ),
    );
  }
}

/// Same route→bin mapping as supervisor auto-load (from route_stops).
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
