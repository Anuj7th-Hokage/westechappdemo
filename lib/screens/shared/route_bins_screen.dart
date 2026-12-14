import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/route_repository.dart';
import 'package:wastech_field/repository/task_repository.dart';
import 'package:wastech_field/repository/weight_repository.dart';
import 'package:wastech_field/screens/employee/bean_weight_screen.dart';
import 'package:wastech_field/screens/shared/qr_pick_screen.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/duty.dart';
import 'package:wastech_field/utils/route_bin_slots.dart';
import 'package:wastech_field/utils/weight_entry_lookup.dart';
/// Route detail: header + route_stop bins (Make Empty + QR).
/// Used for every cleaning route (Terminal Loop A, Cargo & Apron, etc.).
class RouteBinsScreen extends StatefulWidget {
  const RouteBinsScreen({
    super.key,
    required this.taskId,
    this.allowCollect = true,
  });

  final int taskId;
  final bool allowCollect;

  @override
  State<RouteBinsScreen> createState() => _RouteBinsScreenState();
}

class _RouteBinsScreenState extends State<RouteBinsScreen> {
  final _tasks = TaskRepository();
  final _weights = WeightRepository();
  final _routes = RouteRepository();

  TaskView? _task;
  List<RouteStopView> _stops = [];
  Map<int, WeightEntry> _weightByBinId = {};
  bool _loading = true;
  bool _busy = false;
  bool _routeCleanDialogShown = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final task = await _tasks.getById(widget.taskId);
    if (task == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final stops = await _routes.stopsFor(task.routeId);
    final weights = await _weights.forTask(task.id);
    if (!mounted) return;
    final byBin = taskWeightEntriesByBinId(weights, taskId: task.id);
    setState(() {
      _task = task;
      _stops = stops;
      _weightByBinId = byBin;
      _loading = false;
    });
    assert(() {
      for (final stop in stops) {
        final entry = byBin[stop.binId];
        if (entry != null) {
          assert(
            entry.binId == stop.binId && entry.taskId == task.id,
            'weight bin ${entry.binId} must match stop ${stop.binId} on task ${task.id}',
          );
        }
      }
      return true;
    }());
    _maybeShowRouteCleanDialog();
  }

  WeightEntry? _entryFor(RouteStopView stop) => _weightByBinId[stop.binId];

  bool get _allBinsComplete {
    if (_stops.isEmpty) return false;
    for (final stop in _stops) {
      if (_entryFor(stop) == null) return false;
    }
    return true;
  }

  void _maybeShowRouteCleanDialog() {
    if (!mounted || _routeCleanDialogShown || !_allBinsComplete) return;
    _routeCleanDialogShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          Future<void>.delayed(const Duration(seconds: 1), () {
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          });
          return const AlertDialog(
            title: Text(
              'This route is fully clean',
              textAlign: TextAlign.center,
            ),
          );
        },
      );
    });
  }

  String _windowLabel(TaskView task) => task.assignedWindow;

  Future<void> _openCompleted(RouteStopView stop) async {
    final task = _task;
    final entry = _entryFor(stop);
    if (task == null || entry == null) return;
    final user = context.read<SessionController>().user;
    if (user == null) return;
    final streams = _stops.map((item) => item.stream).toSet().toList();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BeanWeightScreen(
          userId: user.id,
          taskId: task.id,
          binId: stop.binId,
          binNo: stop.binNo,
          beanLabel: stop.binNo,
          beanStream: stop.stream,
          binAddress: stop.locationLine,
          requiredStreams: streams,
          existing: entry,
          readOnly: true,
        ),
      ),
    );
  }

  Future<void> _makeEmpty(RouteStopView stop) async {
    if (_busy || !widget.allowCollect) return;
    if (!await requireSignedIn(context) || !mounted) return;
    final task = _task;
    if (task == null) return;
    if (_entryFor(stop) != null) {
      await _openCompleted(stop);
      return;
    }

    setState(() => _busy = true);
    try {
      final picked = await Navigator.push<BinRecord>(
        context,
        MaterialPageRoute(
          builder: (_) => QrPickScreen(
            title: stop.binNo,
            bins: [stop.toBin()],
            rejectMessage:
                'Wrong QR. Scan the shared bin QR (${CommonBinQr.value}).',
            requireScan: true,
            cameraOnly: true,
          ),
        ),
      );
      if (picked == null || !mounted) return;

      final user = context.read<SessionController>().user;
      if (user == null) return;

      // Existing BeanWeightScreen — opens blank (empty kg / subtype fields).
      // Do not load or pass prior weight values.
      final streams = _stops.map((item) => item.stream).toSet().toList();
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BeanWeightScreen(
            userId: user.id,
            taskId: task.id,
            binId: picked.id,
            binNo: picked.binNo,
            beanLabel: stop.binNo,
            beanStream: stop.stream,
            binAddress: stop.locationLine,
            requiredStreams: streams,
          ),
        ),
      );
      if (saved == true && mounted) {
        await _load();
        if (mounted) bumpLists(context);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final task = _task;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Route')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : task == null
          ? const Center(child: Text('Route not found'))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pinned: route + shift stay fixed while content scrolls.
                Material(
                  color: AppColors.canvas,
                  elevation: 0.5,
                  shadowColor: Colors.black26,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: _RouteHeader(
                      windowLabel: _windowLabel(task),
                      routeName: task.routeName,
                      dateLabel: AppDates.friendly(
                        AppDates.parseDay(task.taskDate),
                      ),
                      description: task.description,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                    children: [
                      _SectionBanner(
                        label: 'Bins',
                        style: styles.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_stops.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: Text('No bins on this route.')),
                        )
                      else
                        _RouteBinJourneyLine(
                          stops: _stops,
                          slotLabels: RouteBinSlots.forTask(task, _stops.length),
                          entryFor: _entryFor,
                          allowCollect: widget.allowCollect,
                          busy: _busy,
                          onMakeEmpty: _makeEmpty,
                          onOpenCompleted: _openCompleted,
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

}

class _SectionBanner extends StatelessWidget {
  const _SectionBanner({required this.label, this.style});

  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.selection,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: style),
    );
  }
}

class _RouteHeader extends StatelessWidget {
  const _RouteHeader({
    required this.windowLabel,
    required this.routeName,
    required this.dateLabel,
    this.description,
  });

  final String windowLabel;
  final String routeName;
  final String dateLabel;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            routeName,
            style: styles.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              height: 1.2,
            ),
          ),
          if (windowLabel.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              windowLabel,
              style: styles.titleSmall?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 8),
          _MetaRow(label: 'Date', value: dateLabel),
          if (description != null && description!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            _MetaRow(label: 'Notes', value: description!.trim()),
          ],
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return RichText(
      text: TextSpan(
        style: styles.bodyMedium?.copyWith(color: AppColors.muted, height: 1.35),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}

void _showBinStatusInfo(
  BuildContext context, {
  required RouteStopView stop,
  required String slotLabel,
  required WeightEntry? entry,
  required VoidCallback? onOpenCompleted,
}) {
  final completed = entry != null;
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(stop.placeName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bin: ${stop.binNo}'),
          if (slotLabel.trim().isNotEmpty) Text('Time: ${slotLabel.trim()}'),
          const SizedBox(height: 6),
          Text('Status: ${completed ? 'Completed' : 'Pending'}'),
          const SizedBox(height: 6),
          Text('Name: ${stop.binNo}'),
          Text('Address: ${stop.locationLine}'),
          if (entry != null) ...[
            const SizedBox(height: 6),
            Text('Reading: ${entry.result}'),
            if (entry.kilograms != null)
              Text('Weight: ${entry.kilograms!.toStringAsFixed(1)} kg'),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
        if (completed && onOpenCompleted != null)
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              onOpenCompleted();
            },
            child: const Text('Open record'),
          ),
      ],
    ),
  );
}

class _RouteBinJourneyLine extends StatelessWidget {
  const _RouteBinJourneyLine({
    required this.stops,
    required this.slotLabels,
    required this.entryFor,
    required this.allowCollect,
    required this.busy,
    required this.onMakeEmpty,
    required this.onOpenCompleted,
  });

  final List<RouteStopView> stops;
  final List<String> slotLabels;
  final WeightEntry? Function(RouteStopView stop) entryFor;
  final bool allowCollect;
  final bool busy;
  final Future<void> Function(RouteStopView stop) onMakeEmpty;
  final Future<void> Function(RouteStopView stop) onOpenCompleted;

  String _slotFor(int index) {
    if (index < 0 || index >= slotLabels.length) return '';
    return slotLabels[index];
  }

  int _currentIndex() {
    for (var i = 0; i < stops.length; i++) {
      if (entryFor(stops[i]) == null) return i;
    }
    return stops.isEmpty ? 0 : stops.length - 1;
  }

  _JourneyStatus _statusFor(int index, bool completed, int current) {
    if (completed) return _JourneyStatus.completed;
    if (index == current) return _JourneyStatus.now;
    return _JourneyStatus.next;
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final current = _currentIndex();
    final done = stops.where((s) => entryFor(s) != null).length;
    final allComplete = stops.isNotEmpty && done == stops.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (allComplete)
          _RouteCompletedBanner(binCount: stops.length)
        else
          Text(
            '$done of ${stops.length} bins on this route',
            style: styles.labelMedium?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        const SizedBox(height: 12),
        for (var i = 0; i < stops.length; i++)
          _VerticalJourneyBinRow(
            stop: stops[i],
            slotLabel: _slotFor(i),
            entry: entryFor(stops[i]),
            status: _statusFor(i, entryFor(stops[i]) != null, current),
            isFirst: i == 0,
            isLast: i == stops.length - 1,
            routeFullyComplete: allComplete,
            segmentAboveDone:
                allComplete || (i > 0 && entryFor(stops[i - 1]) != null),
            segmentBelowDone: allComplete || entryFor(stops[i]) != null,
            allowCollect: allowCollect,
            busy: busy,
            onMakeEmpty: () => onMakeEmpty(stops[i]),
            onOpenCompleted: entryFor(stops[i]) == null
                ? null
                : () => onOpenCompleted(stops[i]),
          ),
      ],
    );
  }
}

class _RouteCompletedBanner extends StatelessWidget {
  const _RouteCompletedBanner({required this.binCount});

  final int binCount;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.selection,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.pass.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.pass,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Route completed',
                  style: styles.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'All $binCount bins weighed on this route',
                  style: styles.bodySmall?.copyWith(
                    color: AppColors.muted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _JourneyStatus { completed, now, next }

class _VerticalJourneyBinRow extends StatelessWidget {
  const _VerticalJourneyBinRow({
    required this.stop,
    required this.slotLabel,
    required this.entry,
    required this.status,
    required this.isFirst,
    required this.isLast,
    required this.routeFullyComplete,
    required this.segmentAboveDone,
    required this.segmentBelowDone,
    required this.allowCollect,
    required this.busy,
    required this.onMakeEmpty,
    this.onOpenCompleted,
  });

  final RouteStopView stop;
  final String slotLabel;
  final WeightEntry? entry;
  final _JourneyStatus status;
  final bool isFirst;
  final bool isLast;
  final bool routeFullyComplete;
  final bool segmentAboveDone;
  final bool segmentBelowDone;
  final bool allowCollect;
  final bool busy;
  final VoidCallback onMakeEmpty;
  final VoidCallback? onOpenCompleted;

  String get _statusLabel {
    return switch (status) {
      _JourneyStatus.completed => 'Completed',
      _JourneyStatus.now => 'Now',
      _JourneyStatus.next => 'Next',
    };
  }

  Color get _statusColor {
    return switch (status) {
      _JourneyStatus.completed => AppColors.pass,
      _JourneyStatus.now => AppColors.primary,
      _JourneyStatus.next => AppColors.muted,
    };
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final completed = entry != null;
    final isNow = status == _JourneyStatus.now;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                if (!isFirst)
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 2.5,
                        color: segmentAboveDone
                            ? AppColors.pass
                            : AppColors.line,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 6),
                _TrackNode(
                  status: status,
                  isRouteFinish: isLast &&
                      routeFullyComplete &&
                      status == _JourneyStatus.completed,
                ),
                if (!isLast)
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 2.5,
                        color: segmentBelowDone
                            ? AppColors.pass
                            : AppColors.line,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 6),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              decoration: BoxDecoration(
                color: routeFullyComplete
                    ? AppColors.selection.withValues(alpha: 0.35)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: routeFullyComplete
                      ? AppColors.pass.withValues(alpha: 0.28)
                      : isNow
                          ? AppColors.primary.withValues(alpha: 0.4)
                          : AppColors.line,
                  width: isNow && !routeFullyComplete ? 1.5 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          stop.placeName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: styles.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            color: AppColors.ink,
                          ),
                        ),
                        if (slotLabel.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  slotLabel.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: styles.bodySmall?.copyWith(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _statusColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            _statusLabel,
                            style: styles.labelSmall?.copyWith(
                              color: _statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  _JourneyActions(
                    completed: completed,
                    allowCollect: allowCollect,
                    busy: busy,
                    onInfo: () => _showBinStatusInfo(
                      context,
                      stop: stop,
                      slotLabel: slotLabel,
                      entry: entry,
                      onOpenCompleted: onOpenCompleted,
                    ),
                    onMakeEmpty: onMakeEmpty,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackNode extends StatelessWidget {
  const _TrackNode({
    required this.status,
    this.isRouteFinish = false,
  });

  final _JourneyStatus status;
  final bool isRouteFinish;

  @override
  Widget build(BuildContext context) {
    if (status == _JourneyStatus.completed && isRouteFinish) {
      return Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.pass, width: 3),
          boxShadow: [
            BoxShadow(
              color: AppColors.pass.withValues(alpha: 0.28),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(
          Icons.flag_rounded,
          size: 15,
          color: AppColors.pass,
        ),
      );
    }

    return switch (status) {
      _JourneyStatus.completed => Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: AppColors.pass,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check_rounded,
          size: 14,
          color: Colors.white,
        ),
      ),
      _JourneyStatus.now => Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: AppColors.primary, width: 3),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
      _JourneyStatus.next => Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: AppColors.pending, width: 2.5),
        ),
      ),
    };
  }
}

class _JourneyActions extends StatelessWidget {
  const _JourneyActions({
    required this.completed,
    required this.allowCollect,
    required this.busy,
    required this.onInfo,
    required this.onMakeEmpty,
  });

  final bool completed;
  final bool allowCollect;
  final bool busy;
  final VoidCallback onInfo;
  final VoidCallback onMakeEmpty;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (completed)
          IconButton(
            tooltip: 'Info',
            visualDensity: VisualDensity.compact,
            onPressed: onInfo,
            icon: Icon(
              Icons.info_outline_rounded,
              size: 22,
              color: AppColors.pass.withValues(alpha: 0.9),
            ),
          )
        else ...[
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.transparent,
              border: Border.all(color: AppColors.pending, width: 2),
            ),
          ),
          if (allowCollect)
            IconButton(
              tooltip: 'Scan QR',
              visualDensity: VisualDensity.compact,
              onPressed: busy ? null : onMakeEmpty,
              icon: Icon(
                Icons.qr_code_scanner_rounded,
                size: 24,
                color: busy ? AppColors.muted : AppColors.primary,
              ),
            ),
        ],
      ],
    );
  }
}
