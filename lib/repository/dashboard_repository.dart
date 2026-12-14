import 'dart:async';

import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/inspection_repository.dart';
import 'package:wastech_field/repository/task_repository.dart';
import 'package:wastech_field/utils/app_dates.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.tasks,
    required this.inspections,
    required this.todayTasks,
    required this.todayPending,
    required this.todayCompleted,
  });

  final int tasks;
  final int inspections;
  final List<TaskView> todayTasks;
  final int todayPending;
  final int todayCompleted;
}

class DashboardRepository {
  final _tasks = TaskRepository();
  final _inspections = InspectionRepository();

  Future<DashboardSummary> load(AppUser user) async {
    final employeeId = user.isSupervisor ? null : user.id;
    final today = AppDates.day(DateTime.now());
    final (openTasks, inspections, datedTasks) = await (
      _tasks.list(status: 0, employeeId: employeeId),
      _inspections.list(status: 'Pending', employeeId: employeeId),
      _tasks.list(employeeId: employeeId, onDate: today),
    ).wait;

    final todayTasks = [
      for (final task in datedTasks)
        if (task.taskDate == today) task,
    ];

    var todayPending = 0;
    var todayCompleted = 0;
    for (final task in todayTasks) {
      if (task.isCompleted) {
        todayCompleted++;
      } else {
        todayPending++;
      }
    }

    return DashboardSummary(
      tasks: openTasks.length,
      inspections: inspections.length,
      todayTasks: todayTasks,
      todayPending: todayPending,
      todayCompleted: todayCompleted,
    );
  }
}