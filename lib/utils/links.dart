import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wastech_field/utils/toast.dart';

Future<void> openDirections(
  BuildContext context,
  double? latitude,
  double? longitude,
) async {
  if (latitude == null ||
      longitude == null ||
      (latitude == 0 && longitude == 0)) {
    showToast(context, 'Could not find the Location');
    return;
  }
  final uri = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&travelmode=driving',
  );
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showToast(context, 'Could not find the Location');
    }
  } catch (_) {
    if (context.mounted) showToast(context, 'Could not find the Location');
  }
}

Future<void> dial(BuildContext context, String? mobile) async {
  final number = mobile?.trim() ?? '';
  if (number.isEmpty) {
    showToast(context, 'No mobile number');
    return;
  }
  final uri = Uri(scheme: 'tel', path: number);
  try {
    final opened = await launchUrl(uri);
    if (!opened && context.mounted) {
      showToast(context, 'Could not start the call');
    }
  } catch (_) {
    if (context.mounted) showToast(context, 'Could not start the call');
  }
}
