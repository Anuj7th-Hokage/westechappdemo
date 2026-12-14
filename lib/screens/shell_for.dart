import 'package:flutter/material.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/screens/employee/employee_shell.dart';
import 'package:wastech_field/screens/supervisor/supervisor_shell.dart';

Widget shellFor(AppUser user) {
  if (user.role == 'supervisor') return const SupervisorShell();
  return const EmployeeShell();
}
