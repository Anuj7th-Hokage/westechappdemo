import 'package:flutter/material.dart';
import 'package:wastech_field/screens/shared/dashboard_screen.dart';
import 'package:wastech_field/screens/supervisor/inspection_form_screen.dart';
import 'package:wastech_field/screens/supervisor/inspection_tab.dart';
import 'package:wastech_field/screens/supervisor/route_tab.dart';
import 'package:wastech_field/screens/supervisor/task_form_screen.dart';
import 'package:wastech_field/screens/supervisor/team_attendance_screen.dart';
import 'package:wastech_field/utils/duty.dart';
import 'package:wastech_field/widgets/field_shell.dart';

class SupervisorShell extends StatefulWidget {
  const SupervisorShell({super.key});

  @override
  State<SupervisorShell> createState() => _SupervisorShellState();
}

class _SupervisorShellState extends State<SupervisorShell> {
  static const _home = 0;
  static const _jobs = 1;
  static const _attendance = 2;
  static const _inspections = 3;

  int _index = _home;
  int _routeSegment = 0;
  int _inspectionSegment = 0;

  void _selectTab(int index) {
    if (_index == index) return;
    setState(() {
      _index = index;
      _routeSegment = 0;
      _inspectionSegment = 0;
    });
  }

  Future<void> _addTask() async {
    if (!await requireSignedIn(context) || !mounted) return;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const TaskFormScreen()),
    );
  }

  Future<void> _addInspection() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const InspectionFormScreen()),
    );
  }

  Widget? _fab() {
    if (_index == _jobs && _routeSegment == 0) {
      return FloatingActionButton.extended(
        onPressed: _addTask,
        icon: const Icon(Icons.add),
        label: const Text('Add route'),
      );
    }
    if (_index == _inspections && _inspectionSegment == 0) {
      return FloatingActionButton.extended(
        onPressed: _addInspection,
        icon: const Icon(Icons.add),
        label: const Text('Add Complaint'),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FieldShell(
      supervisor: true,
      tabIndex: _index,
      onTab: _selectTab,
      fab: _fab(),
      tabs: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.route_outlined),
          selectedIcon: Icon(Icons.route_rounded),
          label: 'Routes',
        ),
        NavigationDestination(
          icon: Icon(Icons.event_available_outlined),
          selectedIcon: Icon(Icons.event_available_rounded),
          label: 'Attendance',
        ),
        NavigationDestination(
          icon: Icon(Icons.fact_check_outlined),
          selectedIcon: Icon(Icons.fact_check_rounded),
          label: 'Complaint',
        ),
      ],
      body: switch (_index) {
        _home => DashboardScreen(
          onRoute: () => _selectTab(_jobs),
        ),
        _jobs => SupervisorRouteTab(
          onSegment: (segment) => setState(() => _routeSegment = segment),
        ),
        _attendance => const TeamAttendanceScreen(),
        _ => SupervisorInspectionTab(
          onSegment: (segment) => setState(() => _inspectionSegment = segment),
        ),
      },
    );
  }
}
