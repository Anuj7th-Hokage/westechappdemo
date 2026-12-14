import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/utils/toast.dart';

Future<bool> requireSignedIn(BuildContext context) async {
  final session = context.read<SessionController>();
  await session.refreshAttendance();
  if (!session.isOnDuty) {
    if (context.mounted) showToast(context, 'Punch in first');
    return false;
  }
  return true;
}
