import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/route_repository.dart';
import 'package:wastech_field/repository/task_repository.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/duty.dart';
import 'package:wastech_field/utils/route_bin_slots.dart';
import 'package:wastech_field/utils/toast.dart';
import 'package:wastech_field/widgets/common.dart';

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, this.taskId});

  final int? taskId;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _tasks = TaskRepository();
  final _routes = RouteRepository();
  final _users = UserRepository();

  DateTime _date = DateTime.now();
  List<AppUser> _handlers = [];
  List<FieldRoute> _routeList = [];
  List<RouteStopView> _stops = [];
  int? _handlerId;
  int? _routeId;
  DutyShift _shift = DutyShifts.pickForNow();
  bool _loading = true;
  bool _saving = false;
  bool _loadingStops = false;

  bool get _editing => widget.taskId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  TimeOfDay? _parseTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  DutyShift _shiftFromBeans(List<TaskBean> beans, String routeShift) {
    if (beans.isNotEmpty) {
      final start = _parseTime(beans.first.windowStart);
      final end = _parseTime(beans.first.windowEnd);
      if (start != null && end != null) {
        final matched = DutyShifts.all.where(
          (shift) =>
              shift.startHour == start.hour && shift.endHour == end.hour,
        );
        if (matched.isNotEmpty) return matched.first;
      }
    }
    return DutyShifts.byLabel(routeShift);
  }

  Future<void> _load() async {
    final handlers = await _users.byRoles(const ['handler', 'bin_handler']);
    final routes = await _routes.all();
    TaskView? task;
    if (widget.taskId != null) {
      task = await _tasks.getById(widget.taskId!);
    }
    if (!mounted) return;
    setState(() {
      _handlers = handlers;
      _routeList = routes;
      if (task == null) {
        _shift = DutyShifts.pickForNow();
      } else {
        _title.text = task.title;
        _description.text = task.description ?? '';
        _date = AppDates.parseDay(task.taskDate);
        _handlerId = task.handler1Id;
        _routeId = task.routeId;
        _shift = _shiftFromBeans(task.beans, task.routeShift);
      }
      _loading = false;
    });
    if (_routeId != null) await _loadStops(_routeId!);
  }

  Future<void> _loadStops(int routeId) async {
    setState(() => _loadingStops = true);
    final stops = await _routes.stopsFor(routeId);
    if (!mounted) return;
    setState(() {
      _stops = stops;
      _loadingStops = false;
    });
  }

  void _onRouteChanged(int? value) {
    setState(() {
      _routeId = value;
      _stops = [];
      if (value != null) {
        final route = _routeList.firstWhere((item) => item.id == value);
        _title.text = route.name;
        _shift = DutyShifts.byLabel(route.shift);
      }
    });
    if (value != null) _loadStops(value);
  }

  /// Unique waste streams from route bins, in stop order — no manual add.
  List<TaskBean> _beansFromStops() {
    final seen = <String>{};
    final beans = <TaskBean>[];
    for (final stop in _stops) {
      if (!seen.add(stop.stream)) continue;
      beans.add(
        TaskBean(
          stream: stop.stream,
          sortOrder: beans.length,
          windowStart: _shift.windowStart,
          windowEnd: _shift.windowEnd,
        ),
      );
    }
    return beans;
  }

  Future<void> _save() async {
    if (!await requireSignedIn(context) || !mounted) return;
    if (_routeId == null) {
      showToast(context, 'Choose a route');
      return;
    }
    if (_handlerId == null) {
      showToast(context, 'Choose a Handler');
      return;
    }
    if (_stops.isEmpty) {
      showToast(context, 'This route has no bins yet');
      return;
    }
    final beans = _beansFromStops();
    if (beans.isEmpty) {
      showToast(context, 'No bins found on this route');
      return;
    }
    final user = context.read<SessionController>().user;
    if (user == null) return;
    setState(() => _saving = true);
    final description = _description.text.trim();
    final routeName = _routeList
        .where((route) => route.id == _routeId)
        .map((route) => route.name)
        .firstOrNull;
    final title = _title.text.trim().isEmpty
        ? (routeName ?? 'Route')
        : _title.text.trim();
    if (_editing) {
      await _tasks.update(
        id: widget.taskId!,
        title: title,
        description: description.isEmpty ? null : description,
        taskDate: AppDates.day(_date),
        routeId: _routeId!,
        driverId: _handlerId!,
        handler1Id: _handlerId!,
        handler2Id: null,
        handler3Id: null,
        beans: beans,
      );
    } else {
      await _tasks.create(
        title: title,
        description: description.isEmpty ? null : description,
        taskDate: AppDates.day(_date),
        routeId: _routeId!,
        driverId: _handlerId!,
        handler1Id: _handlerId!,
        handler2Id: null,
        handler3Id: null,
        createdBy: user.id,
        beans: beans,
      );
    }
    if (!mounted) return;
    bumpLists(context);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: Text(_editing ? 'Edit route' : 'Add route')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                _FormSection(
                  title: 'Route',
                  subtitle: 'Pick a route — bins load automatically',
                  child: Column(
                    children: [
                      _PickerTile(
                        icon: Icons.calendar_today_rounded,
                        label: 'Work date',
                        value: AppDates.friendly(_date),
                        onTap: () async {
                          final picked = await pickDate(context, _date);
                          if (picked != null) setState(() => _date = picked);
                        },
                      ),
                      const SizedBox(height: 12),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Route',
                          prefixIcon: Icon(Icons.route_rounded),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            isDense: true,
                            value: _routeId,
                            hint: const Text('Choose route'),
                            items: [
                              for (final route in _routeList)
                                DropdownMenuItem(
                                  value: route.id,
                                  child: Text(route.name),
                                ),
                            ],
                            onChanged: _onRouteChanged,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _FormSection(
                  title: 'Shift window',
                  subtitle: 'Two-hour slot for this run',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final shift in DutyShifts.all)
                            _ShiftChip(
                              label: shift.shortLabel,
                              detail: shift.timingLine,
                              selected: _shift.label == shift.label,
                              onTap: () => setState(() => _shift = shift),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Window: ${_shift.timingLine}',
                        style: styles.labelMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _FormSection(
                  title: 'Bins on route',
                  subtitle: _routeId == null
                      ? 'Select a route to see bins'
                      : _loadingStops
                      ? 'Loading bins…'
                      : '${_stops.length} bin${_stops.length == 1 ? '' : 's'} · no need to add manually',
                  child: _BinList(
                    loading: _loadingStops,
                    stops: _stops,
                    hasRoute: _routeId != null,
                    slotLabels: RouteBinSlots.forWindow(
                      windowStart: _shift.windowStart,
                      windowEnd: _shift.windowEnd,
                      count: _stops.length,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _FormSection(
                  title: 'Assign to',
                  subtitle: 'One Handler for this route',
                  child: UserDropdown(
                    label: 'Handler',
                    value: _handlerId,
                    users: _handlers,
                    onChanged: (value) => setState(() => _handlerId = value),
                  ),
                ),
                const SizedBox(height: 14),
                _FormSection(
                  title: 'Notes',
                  subtitle: 'Optional for the team',
                  child: TextField(
                    controller: _description,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Notes',
                      hintText: 'Optional',
                      alignLabelWithHint: true,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(_editing ? 'Save route' : 'Create route'),
                ),
              ],
            ),
    );
  }
}

class _ShiftChip extends StatelessWidget {
  const _ShiftChip({
    required this.label,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 0 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: styles.titleSmall?.copyWith(
                  color: selected ? Colors.white : AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: styles.labelSmall?.copyWith(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.85)
                      : AppColors.muted,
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

class _BinList extends StatelessWidget {
  const _BinList({
    required this.loading,
    required this.stops,
    required this.hasRoute,
    required this.slotLabels,
  });

  final bool loading;
  final List<RouteStopView> stops;
  final bool hasRoute;
  final List<String> slotLabels;

  String _slotFor(int index) {
    if (index < 0 || index >= slotLabels.length) return '';
    return slotLabels[index];
  }

  @override
  Widget build(BuildContext context) {
    if (!hasRoute) {
      return const _EmptyHint(
        icon: Icons.route_rounded,
        message: 'Choose a route above to load its bins.',
      );
    }
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (stops.isEmpty) {
      return const _EmptyHint(
        icon: Icons.delete_outline_rounded,
        message: 'No bins are assigned to this route yet.',
      );
    }
    return Column(
      children: [
        for (var i = 0; i < stops.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _BinTile(
            index: i + 1,
            stop: stops[i],
            slotLabel: _slotFor(i),
          ),
        ],
      ],
    );
  }
}

class _BinTile extends StatelessWidget {
  const _BinTile({
    required this.index,
    required this.stop,
    required this.slotLabel,
  });

  final int index;
  final RouteStopView stop;
  final String slotLabel;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.selection,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$index',
              style: styles.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stop.placeName,
                  style: styles.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (slotLabel.trim().isNotEmpty) slotLabel.trim(),
                    stop.binNo,
                  ].join(' · '),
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

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.muted, size: 28),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: styles.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: styles.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Material(
      color: AppColors.selection,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      style: styles.labelMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: styles.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
