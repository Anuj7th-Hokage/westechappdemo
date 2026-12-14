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
import 'package:wastech_field/utils/duty.dart';
import 'package:wastech_field/utils/toast.dart';

/// Set to `false` to bypass QR scan for testing (goes straight to weight entry).
const bool _requireBeanQrScan = true;

/// Handler Collect flow: scan current bean QR, enter weights, advance one by one.
class CollectScreen extends StatefulWidget {
  const CollectScreen({super.key, required this.taskId});

  final int taskId;

  @override
  State<CollectScreen> createState() => _CollectScreenState();
}

class _CollectScreenState extends State<CollectScreen> {
  final _tasks = TaskRepository();
  final _weights = WeightRepository();
  final _routes = RouteRepository();

  TaskView? _task;
  List<RouteStopView> _stops = [];
  Set<String> _done = {};
  bool _loading = true;
  bool _busy = false;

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
    final saved = await _weights.forTask(task.id);
    if (!mounted) return;
    setState(() {
      _task = task;
      _stops = stops;
      _done = saved.map((entry) => entry.stream).toSet();
      _loading = false;
    });
  }

  List<TaskBean> get _beans {
    final task = _task;
    if (task == null) return const [];
    if (task.beans.isNotEmpty) return task.beans;
    return [
      for (var i = 0; i < task.streams.length; i++)
        TaskBean(stream: task.streams[i], sortOrder: i),
    ];
  }

  int get _currentIndex {
    final beans = _beans;
    for (var i = 0; i < beans.length; i++) {
      if (!_done.contains(beans[i].stream)) return i;
    }
    return beans.isEmpty ? 0 : beans.length - 1;
  }

  RouteStopView? _stopFor(String stream) {
    for (final stop in _stops) {
      if (stop.stream == stream) return stop;
    }
    return null;
  }

  String _windowText(TaskBean bean) {
    final start = bean.windowStart?.trim() ?? '';
    final end = bean.windowEnd?.trim() ?? '';
    if (start.isEmpty && end.isEmpty) return '—';
    if (start.isNotEmpty && end.isNotEmpty) return '$start – $end';
    return start.isNotEmpty ? start : end;
  }

  Future<void> _scanCurrent() => _openQrFor(_beans[_currentIndex]);

  Future<void> _openQrFor(TaskBean bean) async {
    if (_busy) return;
    if (!await requireSignedIn(context) || !mounted) return;
    final task = _task;
    final beans = _beans;
    if (task == null || beans.isEmpty) return;

    final stop = _stopFor(bean.stream);
    if (stop == null) {
      showToast(context, 'No bin found for ${bean.stream}');
      return;
    }

    setState(() => _busy = true);
    try {
      BinRecord? picked;
      if (_requireBeanQrScan) {
        // Direct camera — no intermediate "Scan Wet" pick screen.
        picked = await Navigator.push<BinRecord>(
          context,
          MaterialPageRoute(
            builder: (_) => QrPickScreen(
              title: bean.stream,
              bins: [stop.toBin()],
              rejectMessage: 'Wrong QR. Scan ${bean.stream} only.',
              requireScan: true,
              cameraOnly: true,
            ),
          ),
        );
        if (picked == null || !mounted) return;
      } else {
        picked = stop.toBin();
      }

      final user = context.read<SessionController>().user;
      if (user == null) return;

      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BeanWeightScreen(
            userId: user.id,
            taskId: task.id,
            binId: picked!.id,
            binNo: picked.binNo,
            beanLabel: stop.binNo,
            beanStream: bean.stream,
            binAddress: stop.locationLine,
            requiredStreams: [for (final item in beans) item.stream],
          ),
        ),
      );
      if (saved == true && mounted) {
        await _load();
        if (!mounted) return;
        bumpLists(context);
        final remaining =
            _beans.where((item) => !_done.contains(item.stream)).length;
        if (remaining == 0 && mounted) {
          showToast(context, 'Task complete');
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final task = _task;
    final beans = _beans;
    final total = beans.length;
    final doneCount = beans.where((bean) => _done.contains(bean.stream)).length;
    final progress = total == 0 ? 0.0 : doneCount / total;
    final allDone = total > 0 && doneCount >= total;
    final current = _currentIndex;
    final currentBean = beans.isEmpty ? null : beans[current];
    final nextBean =
        (!allDone && current + 1 < beans.length) ? beans[current + 1] : null;
    final remaining = beans
        .where((bean) => !_done.contains(bean.stream))
        .length;
    final color = currentBean == null
        ? AppColors.primary
        : WasteStreams.byName(currentBean.stream).color;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: Text(task?.routeName ?? 'Collect Waste')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : task == null
          ? const Center(child: Text('Task not found'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              children: [
                // 1) Progress with count + %
                Row(
                  children: [
                    Text(
                      '$doneCount of $total',
                      style: styles.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(progress * 100).round()}%',
                      style: styles.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,
                    backgroundColor: AppColors.line,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 18),

                if (allDone)
                  _SoftCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.pass,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'All beans collected',
                          style: styles.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.pass,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (currentBean != null) ...[
                  // 2) Now collecting status
                  Text(
                    'Now collecting: ${currentBean.stream} — Bean ${current + 1}',
                    style: styles.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 3) Current bean block
                  _SoftCard(
                    accent: color,
                    onTap: _busy ? null : () => _openQrFor(currentBean),
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 24,
                          color: color,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentBean.stream,
                                style: styles.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _windowText(currentBean),
                                style: styles.bodySmall?.copyWith(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 26,
                          color: color.withValues(alpha: 0.8),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 4) Scan QR — opens camera directly
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _scanCurrent,
                      icon: _busy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.qr_code_scanner_rounded, size: 24),
                      label: Text(_busy ? 'Opening…' : 'Scan QR'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 16,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5) Next section
                  _SoftCard(
                    onTap: nextBean == null || _busy
                        ? null
                        : () => _openQrFor(nextBean),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Next',
                          style: styles.labelLarge?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          nextBean == null
                              ? 'Last bean on this route'
                              : nextBean.stream,
                          style: styles.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (nextBean != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _windowText(nextBean),
                            style: styles.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          '$remaining remaining · $doneCount done',
                          style: styles.labelMedium?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // 6) Full bean timetable — truck advances stop by stop
                Row(
                  children: [
                    Icon(
                      Icons.local_shipping_rounded,
                      size: 18,
                      color: AppColors.primary.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'All beans',
                      style: styles.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _SoftCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < beans.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.line),
                        _BeanScheduleRow(
                          bean: beans[i],
                          windowText: _windowText(beans[i]),
                          done: _done.contains(beans[i].stream),
                          current: !allDone && i == current,
                          isFirst: i == 0,
                          isLast: i == beans.length - 1,
                          onTap: _busy ? null : () => _openQrFor(beans[i]),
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

class _SoftCard extends StatelessWidget {
  const _SoftCard({
    required this.child,
    this.accent,
    this.onTap,
    this.padding = const EdgeInsets.fromLTRB(14, 14, 14, 14),
  });

  final Widget child;
  final Color? accent;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final box = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: accent?.withValues(alpha: 0.35) ?? AppColors.line,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.045),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
    if (onTap == null) {
      return Container(padding: padding, decoration: box, child: child);
    }
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: padding,
          decoration: box,
          child: child,
        ),
      ),
    );
  }
}

class _BeanScheduleRow extends StatelessWidget {
  const _BeanScheduleRow({
    required this.bean,
    required this.windowText,
    required this.done,
    required this.current,
    required this.isFirst,
    required this.isLast,
    this.onTap,
  });

  final TaskBean bean;
  final String windowText;
  final bool done;
  final bool current;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final color = WasteStreams.byName(bean.stream).color;
    final railColor = done
        ? AppColors.pass.withValues(alpha: 0.45)
        : current
        ? color.withValues(alpha: 0.55)
        : AppColors.line;

    return Material(
      color: current ? color.withValues(alpha: 0.08) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      child: Row(
        children: [
          // Route rail + truck / stop marker
          SizedBox(
            width: 30,
            height: 36,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!isFirst)
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: 2,
                      height: 10,
                      color: railColor,
                    ),
                  ),
                if (!isLast)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: 2,
                      height: 10,
                      color: done || current
                          ? railColor
                          : AppColors.line,
                    ),
                  ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: current
                      ? Container(
                          key: const ValueKey('truck'),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: color.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Icon(
                            Icons.local_shipping_rounded,
                            size: 15,
                            color: color,
                          ),
                        )
                      : done
                      ? Icon(
                          key: const ValueKey('done'),
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.pass,
                        )
                      : Container(
                          key: const ValueKey('ahead'),
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(
                              color: AppColors.muted.withValues(alpha: 0.55),
                              width: 1.5,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.delete_outline_rounded, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              bean.stream,
              style: styles.titleSmall?.copyWith(
                fontWeight: current || done ? FontWeight.w800 : FontWeight.w600,
                color: done
                    ? AppColors.pass
                    : current
                    ? AppColors.ink
                    : AppColors.muted,
              ),
            ),
          ),
          Text(
            windowText,
            style: styles.labelMedium?.copyWith(
              color: current ? color : AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}
