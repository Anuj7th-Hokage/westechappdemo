import 'package:flutter/material.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/attendance_repository.dart';
import 'package:wastech_field/repository/selected_staff_repository.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/utils/links.dart';

class _StaffRow {
  _StaffRow(this.user, this.selected, this.activity);

  final AppUser user;
  final bool selected;
  final String activity;
}

class MyStaffScreen extends StatefulWidget {
  const MyStaffScreen({super.key});

  @override
  State<MyStaffScreen> createState() => _MyStaffScreenState();
}

class _MyStaffScreenState extends State<MyStaffScreen> {
  final _users = UserRepository();
  final _attendance = AttendanceRepository();
  final _selected = SelectedStaffRepository();
  late final ListRefreshBinding _binding;
  List<_StaffRow> _rows = [];
  bool _loading = true;
  int _gen = 0;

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
    final staff = await _users.byRoles(const ['handler', 'bin_handler']);
    final selected = await _selected.selectedIds();
    final rows = <_StaffRow>[];
    for (final user in staff) {
      final latest = await _attendance.latest(user.id);
      final activity = latest == null
          ? 'No activity'
          : '${latest.date} ${latest.timeIn}';
      rows.add(_StaffRow(user, selected.contains(user.id), activity));
    }
    if (!mounted || gen != _gen) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  Future<void> _toggle(AppUser user) async {
    await _selected.toggle(user.id);
    if (mounted) bumpLists(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Staff')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    'Long-press a name to select staff for assignment.',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
                Expanded(
                  child: _rows.isEmpty
                      ? const Center(child: Text('No Data'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                          itemCount: _rows.length,
                          itemBuilder: (context, index) {
                            final row = _rows[index];
                            final color = row.selected
                                ? Colors.black
                                : Colors.grey;
                            return Card(
                              child: ListTile(
                                onLongPress: () => _toggle(row.user),
                                title: Text(
                                  '${row.user.name} (${row.user.username})',
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${row.user.designation}\n${row.activity}',
                                  style: TextStyle(color: color),
                                ),
                                isThreeLine: true,
                                trailing: IconButton(
                                  icon: const Icon(Icons.call),
                                  onPressed: () =>
                                      dial(context, row.user.mobile),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
