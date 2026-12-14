import 'package:flutter/material.dart';
import 'package:wastech_field/screens/employee/complaints_tab.dart';
import 'package:wastech_field/screens/employee/my_route_tab.dart';
import 'package:wastech_field/screens/shared/attendance_screen.dart';
import 'package:wastech_field/screens/shared/dashboard_screen.dart';
import 'package:wastech_field/widgets/field_shell.dart';

class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key});

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  static const _home = 0;
  static const _jobs = 1;
  static const _attendance = 2;
  static const _complaints = 3;

  int _index = _home;

  void _selectTab(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return FieldShell(
      supervisor: false,
      tabIndex: _index,
      onTab: _selectTab,
      fab: null,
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
          icon: Icon(Icons.report_problem_outlined),
          selectedIcon: Icon(Icons.report_problem_rounded),
          label: 'Complaints',
        ),
      ],
      body: switch (_index) {
        _home => DashboardScreen(
          onRoute: () => _selectTab(_jobs),
        ),
        _jobs => const MyRouteTab(),
        _attendance => const AttendanceScreen(),
        _ => const ComplaintsTab(),
      },
    );
  }
}
