import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/dashboard_repository.dart';
import 'package:wastech_field/repository/route_repository.dart';
import 'package:wastech_field/repository/site_repository.dart';
import 'package:wastech_field/repository/weight_repository.dart';
import 'package:wastech_field/screens/employee/bean_weight_screen.dart';
import 'package:wastech_field/screens/shared/route_bins_screen.dart';
import 'package:wastech_field/screens/shared/sign_in_actions.dart';
import 'package:wastech_field/screens/supervisor/task_form_screen.dart';
import 'package:wastech_field/services/location_service.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/duty.dart';
import 'package:wastech_field/utils/route_bin_slots.dart';
import 'package:wastech_field/utils/weight_entry_lookup.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onRoute,
  });

  final VoidCallback onRoute;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repository = DashboardRepository();
  late final ListRefreshBinding _refreshBinding;
  Future<DashboardSummary>? _summary;
  List<Site> _sites = [];
  (int, bool)? _account;
  bool _shiftBusy = false;
  String? _liveAddress;
  bool _liveAddressLoading = false;

  @override
  void initState() {
    super.initState();
    _refreshBinding = ListRefreshBinding(context, _refresh);
    _loadSites();
    _refreshLiveAddress();
  }

  Future<void> _loadSites() async {
    final sites = await SiteRepository().all();
    if (!mounted) return;
    setState(() => _sites = sites);
  }

  Future<void> _refreshLiveAddress() async {
    if (_liveAddressLoading) return;
    setState(() => _liveAddressLoading = true);
    try {
      final sites = _sites.isEmpty ? await SiteRepository().all() : _sites;
      final (_, address) = await LocationService.captureWithAddress(sites);
      if (!mounted) return;
      setState(() {
        _sites = sites;
        _liveAddress = address;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _liveAddress = 'Location not available');
    } finally {
      if (mounted) setState(() => _liveAddressLoading = false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = Provider.of<SessionController>(context).user;
    final account = user == null ? null : (user.id, user.isSupervisor);
    if (_account == account) return;
    _account = account;
    _summary = user == null ? null : _repository.load(user);
  }

  String get _dutyLocationLine {
    if (_liveAddressLoading && (_liveAddress == null || _liveAddress!.isEmpty)) {
      return 'Getting live location…';
    }
    final address = _liveAddress?.trim();
    if (address != null && address.isNotEmpty) return address;
    return 'Location not available';
  }

  @override
  void dispose() {
    _refreshBinding.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final user = context.read<SessionController>().user;
    if (user == null) return;
    final summary = _repository.load(user);
    setState(() => _summary = summary);
    try {
      await summary;
    } catch (_) {
      // The overview shows the error and a retry action.
    }
    await _refreshLiveAddress();
  }

  Future<void> _toggleShift() async {
    if (_shiftBusy) return;
    setState(() => _shiftBusy = true);
    try {
      if (context.read<SessionController>().isOnDuty) {
        await performSignOut(context);
      } else {
        await performSignIn(context);
      }
      if (mounted) await _refreshLiveAddress();
    } finally {
      if (mounted) setState(() => _shiftBusy = false);
    }
  }

  Future<void> _addRoute() async {
    if (!await requireSignedIn(context) || !mounted) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const TaskFormScreen()),
    );
    if (mounted) await _refresh();
  }

  List<TaskView> _tasksForToday(List<TaskView>? tasks) {
    if (tasks == null) return const [];
    final today = AppDates.day(DateTime.now());
    return [
      for (final task in tasks)
        if (task.taskDate == today) task,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final user = session.user;
    if (user == null) return const SizedBox.shrink();
    final styles = Theme.of(context).textTheme;
    final firstName = user.name.trim().split(RegExp(r'\s+')).first;
    final employee = !user.isSupervisor;

    return SafeArea(
      top: false,
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      firstName.isEmpty ? 'Welcome' : 'Hi, $firstName',
                      style: styles.headlineLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        height: 1.1,
                      ),
                    ),
                  ),
                  if (user.designation.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      user.designation,
                      style: styles.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FutureBuilder<DashboardSummary>(
                    key: ValueKey(_account),
                    future: _summary,
                    builder: (context, snapshot) {
                      final summary = snapshot.data;
                      if (snapshot.hasError &&
                          snapshot.connectionState == ConnectionState.done) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _DutyStatusCard(
                              timeIn: session.todayOpen?.timeIn,
                              locationLine: _dutyLocationLine,
                              busy: _shiftBusy,
                              onTap: _toggleShift,
                            ),
                            if (!employee) ...[
                              const SizedBox(height: 12),
                              _SupervisorRouteTiles(
                                loading: false,
                                pendingCount: 0,
                                onOpenRoutes: widget.onRoute,
                                onAddRoute: _addRoute,
                              ),
                            ],
                            const SizedBox(height: 22),
                            _Surface(
                              onTap: _refresh,
                              child: const Padding(
                                padding: EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.refresh_rounded,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Text('Couldn’t load. Tap to retry.'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      final pending = summary?.tasks;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _DutyStatusCard(
                            timeIn: session.todayOpen?.timeIn,
                            locationLine: _dutyLocationLine,
                            busy: _shiftBusy,
                            onTap: _toggleShift,
                          ),
                          if (!employee) ...[
                            const SizedBox(height: 12),
                            _SupervisorRouteTiles(
                              loading: summary == null,
                              pendingCount: pending ?? 0,
                              onOpenRoutes: widget.onRoute,
                              onAddRoute: _addRoute,
                            ),
                          ],
                          const SizedBox(height: 22),
                          if (employee) ...[
                            _TodayRouteKpis(
                              loading: summary == null,
                              pendingRoutes: summary?.tasks ?? 0,
                              pendingComplaints: summary?.inspections ?? 0,
                            ),
                            const SizedBox(height: 18),
                          ],
                          const _SectionLabel('Today Cleaning Route'),
                          const SizedBox(height: 10),
                          _TodayRoutes(
                            loading: summary == null,
                            tasks: _tasksForToday(summary?.todayTasks),
                            onOpenAll: widget.onRoute,
                            supervisor: !employee,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
    );
  }
}

class _TodayRouteKpis extends StatelessWidget {
  const _TodayRouteKpis({
    required this.loading,
    required this.pendingRoutes,
    required this.pendingComplaints,
  });

  final bool loading;
  final int pendingRoutes;
  final int pendingComplaints;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _KpiCard(
            label: 'Total Pending',
            value: loading ? '…' : '$pendingRoutes',
            icon: Icons.pending_actions_rounded,
            accent: const Color(0xFFB45309),
            soft: const Color(0xFFFFF0D9),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _KpiCard(
            label: 'Pending complaints',
            value: loading ? '…' : '$pendingComplaints',
            icon: Icons.report_problem_rounded,
            accent: AppColors.pending,
            soft: const Color(0xFFFDECEC),
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.soft,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Semantics(
      label: '$label $value',
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: soft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: styles.headlineMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                height: 1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: styles.labelMedium?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupervisorRouteTiles extends StatelessWidget {
  const _SupervisorRouteTiles({
    required this.loading,
    required this.pendingCount,
    required this.onOpenRoutes,
    required this.onAddRoute,
  });

  final bool loading;
  final int pendingCount;
  final VoidCallback onOpenRoutes;
  final VoidCallback onAddRoute;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: _SupervisorActionTile(
            onTap: onAddRoute,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.selection,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Add route',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.titleSmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SupervisorActionTile(
            onTap: onOpenRoutes,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0D9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.route_rounded,
                    color: Color(0xFFB45309),
                    size: 22,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  loading ? '…' : '$pendingCount',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.headlineSmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pending routes',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.labelMedium?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SupervisorActionTile extends StatelessWidget {
  const _SupervisorActionTile({
    required this.onTap,
    required this.child,
  });

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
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
          child: AspectRatio(
            aspectRatio: 1.25,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: SizedBox(
                  width: 140,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top duty strip: on-date, punch-in time, live location — no shift pattern.
class _DutyStatusCard extends StatelessWidget {
  const _DutyStatusCard({
    required this.timeIn,
    required this.locationLine,
    required this.busy,
    required this.onTap,
  });

  final String? timeIn;
  final String locationLine;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final onDuty = timeIn != null;
    final onDate = DateFormat.MMMEd().format(DateTime.now());

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF143528), Color(0xFF1F7A4D)],
          begin: Alignment.centerLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    onDate,
                    style: styles.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    onDuty ? 'Punched in: $timeIn' : 'Not punched in',
                    style: styles.labelMedium?.copyWith(
                      color: const Color(0xFFB8E0C8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    locationLine,
                    style: styles.bodySmall?.copyWith(
                      color: const Color(0xFF9DCFB0),
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: busy ? null : onTap,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.ink,
                disabledBackgroundColor: Colors.white,
                disabledForegroundColor: AppColors.ink,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                minimumSize: const Size(0, 44),
              ),
              child: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(onDuty ? 'Punch Out' : 'Punch In'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayRoutes extends StatefulWidget {
  const _TodayRoutes({
    required this.loading,
    required this.tasks,
    required this.onOpenAll,
    required this.supervisor,
  });

  final bool loading;
  final List<TaskView> tasks;
  final VoidCallback onOpenAll;
  final bool supervisor;

  @override
  State<_TodayRoutes> createState() => _TodayRoutesState();
}

class _TodayRoutesState extends State<_TodayRoutes> {
  final _routes = RouteRepository();
  final _weights = WeightRepository();

  Map<int, List<RouteStopView>> _stopsByRoute = {};
  Map<int, List<WeightEntry>> _weightsByTask = {};
  bool _binsLoading = false;
  List<int> _loadedTaskKeys = const [];

  @override
  void initState() {
    super.initState();
    _syncBins();
  }

  @override
  void didUpdateWidget(covariant _TodayRoutes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameTaskIds(oldWidget.tasks, widget.tasks) ||
        (!widget.loading && oldWidget.loading)) {
      _syncBins();
    }
  }

  bool _sameTaskIds(List<TaskView> a, List<TaskView> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  Future<void> _syncBins() async {
    if (widget.loading || widget.tasks.isEmpty) {
      if (mounted) {
        setState(() {
          _stopsByRoute = {};
          _weightsByTask = {};
          _binsLoading = false;
          _loadedTaskKeys = const [];
        });
      }
      return;
    }
    final keys = widget.tasks.map((task) => task.id).toList();
    if (_binsLoading && _sameIntLists(keys, _loadedTaskKeys)) return;
    setState(() {
      _binsLoading = true;
      _loadedTaskKeys = keys;
    });
    final stops = <int, List<RouteStopView>>{};
    for (final task in widget.tasks) {
      if (stops.containsKey(task.routeId)) continue;
      stops[task.routeId] = await _routes.stopsFor(task.routeId);
    }
    final weights = await _weights.forTasks(keys);
    if (!mounted) return;
    setState(() {
      _stopsByRoute = stops;
      _weightsByTask = weights;
      _binsLoading = false;
    });
  }

  bool _sameIntLists(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _openTask(BuildContext context, int taskId, {required bool completed}) {
    if (completed || !widget.supervisor) {
      Navigator.of(context)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => RouteBinsScreen(
                taskId: taskId,
                allowCollect: !completed,
              ),
            ),
          )
          .then((_) {
            if (mounted) _syncBins();
          });
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskFormScreen(taskId: taskId),
      ),
    );
  }

  Future<void> _openBin(
    BuildContext context,
    TaskView task,
    RouteStopView stop,
    WeightEntry? entry,
  ) async {
    if (entry == null) {
      _openTask(context, task.id, completed: false);
      return;
    }
    final user = context.read<SessionController>().user;
    if (user == null) return;
    final stops = _stopsByRoute[task.routeId] ?? const <RouteStopView>[];
    final streams = stops.map((item) => item.stream).toSet().toList();
    await Navigator.of(context).push<void>(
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

  WeightEntry? _entryFor(TaskView task, RouteStopView stop) {
    final weights = _weightsByTask[task.id] ?? const <WeightEntry>[];
    return weightEntryForStop(weights, stop, taskId: task.id);
  }

  TodayRouteBinStatus _cardStatus(TaskView task) {
    final stops = _stopsByRoute[task.routeId] ?? const <RouteStopView>[];
    final weights = _weightsByTask[task.id] ?? const <WeightEntry>[];
    return todayRouteBinStatus(
      stops: stops,
      weights: weights,
      taskId: task.id,
    );
  }

  Widget _routeRow(BuildContext context, TaskView task) {
    final stops = _stopsByRoute[task.routeId] ?? const <RouteStopView>[];
    final status = _cardStatus(task);
    return _RouteRow(
      task: task,
      binStatus: status,
      supervisor: widget.supervisor,
      binsLoading: _binsLoading,
      stops: stops,
      entryFor: (stop) => _entryFor(task, stop),
      onTap: () => _openTask(
        context,
        task.id,
        completed: status == TodayRouteBinStatus.collected,
      ),
      onBinTap: (stop, entry) => _openBin(context, task, stop, entry),
    );
  }

  List<Widget> _groupedRouteRows(BuildContext context) {
    final collect = <TaskView>[];
    final inProgress = <TaskView>[];
    final collected = <TaskView>[];
    for (final task in widget.tasks) {
      switch (_cardStatus(task)) {
        case TodayRouteBinStatus.collected:
          collected.add(task);
        case TodayRouteBinStatus.inProgress:
          inProgress.add(task);
        case TodayRouteBinStatus.collect:
          collect.add(task);
      }
    }

    final ordered = <TaskView>[...collect, ...inProgress, ...collected];
    if (ordered.isEmpty) return const [];

    final rows = <Widget>[];
    for (var i = 0; i < ordered.length; i++) {
      if (i > 0) {
        rows.add(const Divider(height: 1, indent: 16, endIndent: 16));
      }
      rows.add(_routeRow(context, ordered[i]));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return const _Surface(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (widget.tasks.isEmpty) {
      return _Surface(
        onTap: widget.onOpenAll,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.selection,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.route_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No routes scheduled for cleaning today.',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final children = _groupedRouteRows(context);

    return _Surface(child: Column(children: children));
  }
}

class _RouteRow extends StatefulWidget {
  const _RouteRow({
    required this.task,
    required this.binStatus,
    required this.onTap,
    required this.supervisor,
    required this.stops,
    required this.entryFor,
    required this.onBinTap,
    required this.binsLoading,
  });

  final TaskView task;
  final TodayRouteBinStatus binStatus;
  final VoidCallback onTap;
  final bool supervisor;
  final List<RouteStopView> stops;
  final WeightEntry? Function(RouteStopView stop) entryFor;
  final void Function(RouteStopView stop, WeightEntry? entry) onBinTap;
  final bool binsLoading;

  @override
  State<_RouteRow> createState() => _RouteRowState();
}

class _RouteRowState extends State<_RouteRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final collected = widget.binStatus == TodayRouteBinStatus.collected;
    final String chipLabel;
    if (widget.supervisor) {
      chipLabel = collected ? 'Completed' : 'Edit';
    } else {
      chipLabel = todayRouteBinStatusLabel(widget.binStatus);
    }
    final Color chipBg;
    final Color chipFg;
    if (collected) {
      chipBg = AppColors.pass.withValues(alpha: 0.14);
      chipFg = AppColors.pass;
    } else if (!widget.supervisor &&
        widget.binStatus == TodayRouteBinStatus.inProgress) {
      chipBg = AppColors.selection;
      chipFg = AppColors.primary;
    } else {
      chipBg = const Color(0xFFFFF0D9);
      chipFg = const Color(0xFF92520C);
    }
    final String hint;
    switch (widget.binStatus) {
      case TodayRouteBinStatus.collected:
        hint = widget.supervisor
            ? 'All bins weighed on this route'
            : 'Collection completed';
      case TodayRouteBinStatus.inProgress:
        hint = widget.supervisor
            ? 'Tap to open route'
            : 'Tap to continue collection';
      case TodayRouteBinStatus.collect:
        hint = widget.supervisor
            ? 'Tap to open route'
            : 'Tap to start collection';
    }
    final canExpand = widget.stops.isNotEmpty || widget.binsLoading;
    final headerIcon = collected
        ? Icons.check_rounded
        : Icons.recycling_rounded;
    final headerIconColor = collected ? AppColors.pass : AppColors.primary;
    final headerBg = collected
        ? const Color(0xFFE7F6EE)
        : AppColors.selection;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onTap,
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: headerBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            headerIcon,
                            color: headerIconColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.task.routeName,
                                style: styles.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                hint,
                                style: styles.bodyMedium?.copyWith(
                                  color: AppColors.muted,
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
                            color: chipBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            chipLabel,
                            style: styles.labelSmall?.copyWith(
                              color: chipFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (canExpand)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: _expanded ? 'Hide bins' : 'Show bins',
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: AppColors.muted,
                  ),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
            ],
          ),
          if (_expanded) ...[
            if (widget.binsLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (widget.stops.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...() {
                final slots = RouteBinSlots.forTask(
                  widget.task,
                  widget.stops.length,
                );
                return [
                  for (var i = 0; i < widget.stops.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _TodayBinRow(
                      stop: widget.stops[i],
                      slotLabel: i < slots.length ? slots[i] : '',
                      entry: widget.entryFor(widget.stops[i]),
                      onTap: () => widget.onBinTap(
                        widget.stops[i],
                        widget.entryFor(widget.stops[i]),
                      ),
                    ),
                  ],
                ];
              }(),
            ],
          ],
        ],
      ),
    );
  }
}

class _TodayBinRow extends StatelessWidget {
  const _TodayBinRow({
    required this.stop,
    required this.slotLabel,
    required this.entry,
    required this.onTap,
  });

  final RouteStopView stop;
  final String slotLabel;
  final WeightEntry? entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final completed = entry != null;
    return Material(
      color: AppColors.canvas,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              _TodayBinStatusDot(completed: completed),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stop.placeName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: styles.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (slotLabel.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        slotLabel.trim(),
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
      ),
    );
  }
}

class _TodayBinStatusDot extends StatelessWidget {
  const _TodayBinStatusDot({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    if (completed) {
      return const Icon(
        Icons.check_circle_rounded,
        size: 16,
        color: AppColors.pass,
      );
    }
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.transparent,
        border: Border.all(
          color: AppColors.muted.withValues(alpha: 0.55),
          width: 2,
        ),
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: onTap == null
          ? child
          : InkWell(onTap: onTap, child: child),
    );
  }
}
