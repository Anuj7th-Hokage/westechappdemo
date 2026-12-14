import 'dart:io';

import 'package:flutter/material.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';

const listPadding = EdgeInsets.fromLTRB(12, 12, 12, 88);

class NoData extends StatelessWidget {
  const NoData({super.key, this.message = 'No records to show'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.selection,
              foregroundColor: AppColors.primary,
              child: Icon(Icons.inbox_outlined),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class FactRow extends StatelessWidget {
  const FactRow({super.key, required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style?.copyWith(color: AppColors.muted),
            ),
          ),
          Expanded(
            child: DefaultTextStyle.merge(
              style: style?.copyWith(color: AppColors.ink),
              child: value,
            ),
          ),
        ],
      ),
    );
  }
}

class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.title,
    this.status,
    this.statusColor,
    this.facts = const [],
    this.extra,
    this.actions = const [],
    this.onTap,
  });

  final String title;
  final String? status;
  final Color? statusColor;
  final List<Widget> facts;
  final Widget? extra;
  final List<Widget> actions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: AppColors.ink, height: 1.25);
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
              if (status != null && statusColor != null) ...[
                const SizedBox(width: 8),
                StatusChip(label: status!, color: statusColor!),
              ],
            ],
          ),
          if (facts.isNotEmpty) ...[const SizedBox(height: 6), ...facts],
          if (extra != null) ...[const SizedBox(height: 8), extra!],
          if (actions.isNotEmpty) ...[
            const Divider(height: 16),
            Theme(
              data: Theme.of(context).copyWith(
                textButtonTheme: TextButtonThemeData(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    minimumSize: const Size(44, 36),
                    alignment: Alignment.center,
                  ),
                ),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 4,
                  runSpacing: 0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actions,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? body
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: body,
            ),
    );
  }
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 88});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.recycling_rounded,
        color: Colors.white,
        size: size * 0.58,
      ),
    );
  }
}

class AvatarPhoto extends StatelessWidget {
  const AvatarPhoto({super.key, required this.path, this.radius = 20});

  final String? path;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.selection,
      backgroundImage: imageProvider(path),
    );
  }
}

ImageProvider imageProvider(String? path) {
  final file = existingFile(path);
  if (file != null) return FileImage(file);
  return const AssetImage('assets/images/placeholder.png');
}

File? existingFile(String? path) {
  if (path == null || path.isEmpty) return null;
  final file = File(path);
  if (!file.existsSync()) return null;
  return file;
}

bool isNetworkPhoto(String? path) {
  final value = path?.trim() ?? '';
  return value.startsWith('http://') || value.startsWith('https://');
}

class PhotoBox extends StatelessWidget {
  const PhotoBox({
    super.key,
    required this.path,
    this.height = 160,
    this.label,
    this.tappable = true,
  });

  final String? path;
  final double height;
  final String? label;
  final bool tappable;

  void _openPreview(BuildContext context) {
    showPhotoPreview(context, path: path, label: label);
  }

  @override
  Widget build(BuildContext context) {
    final file = existingFile(path);
    final network = isNetworkPhoto(path);
    final image = file != null
        ? Image.file(
            file,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            width: double.infinity,
            height: height,
          )
        : network
        ? Image.network(
            path!.trim(),
            fit: BoxFit.cover,
            alignment: Alignment.center,
            width: double.infinity,
            height: height,
            errorBuilder: (_, _, _) => Image.asset(
              'assets/images/placeholder.png',
              fit: BoxFit.cover,
              width: double.infinity,
              height: height,
            ),
          )
        : Image.asset(
            'assets/images/placeholder.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            width: double.infinity,
            height: height,
          );

    final thumb = SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            if (tappable && file != null)
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.fullscreen_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (!tappable || file == null) return thumb;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openPreview(context),
        borderRadius: BorderRadius.circular(12),
        child: thumb,
      ),
    );
  }
}

/// Full-screen photo preview shared by every PhotoBox tap.
void showPhotoPreview(
  BuildContext context, {
  required String? path,
  String? label,
}) {
  final file = existingFile(path);
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close photo',
    barrierColor: Colors.black.withValues(alpha: 0.94),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return SafeArea(
        child: Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: file != null
                      ? Image.file(file, fit: BoxFit.contain)
                      : Image.asset(
                          'assets/images/placeholder.png',
                          fit: BoxFit.contain,
                        ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                right: 8,
                child: Row(
                  children: [
                    if (label != null && label.isNotEmpty)
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Close',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class UserDropdown extends StatelessWidget {
  const UserDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.users,
    required this.onChanged,
    this.includeNone = false,
    this.enabled = true,
  });

  final String label;
  final int? value;
  final List<AppUser> users;
  final ValueChanged<int?> onChanged;
  final bool includeNone;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final items = <DropdownMenuItem<int?>>[
      if (includeNone)
        const DropdownMenuItem<int?>(value: null, child: Text('None')),
      for (final user in users)
        DropdownMenuItem<int?>(value: user.id, child: Text(user.name)),
    ];
    final known = items.any((item) => item.value == value);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int?>(
            isExpanded: true,
            isDense: true,
            value: known ? value : null,
            hint: Text(includeNone ? 'None' : 'Select'),
            items: items,
            onChanged: enabled ? onChanged : null,
          ),
        ),
      ),
    );
  }
}

class DateFilterBar extends StatelessWidget {
  const DateFilterBar({
    super.key,
    required this.start,
    required this.end,
    required this.onChanged,
  });

  final DateTime? start;
  final DateTime? end;
  final void Function(DateTime? start, DateTime? end) onChanged;

  static String summary(DateTime? start, DateTime? end) {
    if (start == null && end == null) return 'All dates';
    if (start != null && end == null) return 'From ${AppDates.friendly(start)}';
    if (start == null && end != null) return 'Until ${AppDates.friendly(end)}';
    final from = AppDates.dateOnly(start!);
    final to = AppDates.dateOnly(end!);
    if (from == to) return AppDates.friendly(from);
    if (from.year == to.year && from.month == to.month) {
      return '${from.day}–${to.day} ${_month(from)} ${from.year}';
    }
    if (from.year == to.year) {
      return '${from.day} ${_month(from)} – ${to.day} ${_month(to)} ${from.year}';
    }
    return '${AppDates.friendly(from)} – ${AppDates.friendly(to)}';
  }

  static bool isOrdered(DateTime? start, DateTime? end) {
    if (start == null || end == null) return true;
    return !AppDates.dateOnly(end).isBefore(AppDates.dateOnly(start));
  }

  static String _month(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[value.month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final active = start != null || end != null;
    final label = summary(start, end);
    final preset = _presetFor(start, end);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: active ? AppColors.primary : AppColors.line,
                width: active ? 1.5 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openSearch(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Showing',
                            style: styles.labelMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: styles.titleMedium?.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (active)
                      IconButton(
                        tooltip: 'Clear date filter',
                        onPressed: () => onChanged(null, null),
                        icon: const Icon(Icons.close_rounded),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(
                          Icons.tune_rounded,
                          color: AppColors.muted,
                          size: 22,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _DateChoice(
                label: 'All dates',
                selected: preset == _DatePreset.all,
                onPressed: () => onChanged(null, null),
              ),
              _DateChoice(
                label: 'Today',
                selected: preset == _DatePreset.today,
                onPressed: () => _toggle(_DatePreset.today),
              ),
              _DateChoice(
                label: 'This week',
                selected: preset == _DatePreset.week,
                onPressed: () => _toggle(_DatePreset.week),
              ),
              _DateChoice(
                label: 'This month',
                selected: preset == _DatePreset.month,
                onPressed: () => _toggle(_DatePreset.month),
              ),
              _DateChoice(
                label: 'Custom',
                selected: preset == _DatePreset.custom,
                onPressed: () => _openSearch(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _toggle(_DatePreset preset) {
    if (_presetFor(start, end) == preset) {
      onChanged(null, null);
      return;
    }
    final today = AppDates.dateOnly(DateTime.now());
    switch (preset) {
      case _DatePreset.today:
        onChanged(today, today);
      case _DatePreset.week:
        {
          final week = AppDates.thisWeek(today);
          onChanged(AppDates.parseDay(week.start), AppDates.parseDay(week.end));
        }
      case _DatePreset.month:
        onChanged(
          DateTime(today.year, today.month, 1),
          DateTime(today.year, today.month + 1, 0),
        );
      case _DatePreset.custom:
      case _DatePreset.all:
        onChanged(null, null);
    }
  }

  Future<void> _openSearch(BuildContext context) async {
    final result = await showModalBottomSheet<_DateSearchResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => _DateSearchSheet(start: start, end: end),
    );
    if (result == null) return;
    onChanged(result.start, result.end);
  }
}

enum _DatePreset { all, today, week, month, custom }

_DatePreset _presetFor(DateTime? start, DateTime? end) {
  if (start == null && end == null) return _DatePreset.all;
  if (start == null || end == null) return _DatePreset.custom;
  final from = AppDates.dateOnly(start);
  final to = AppDates.dateOnly(end);
  final today = AppDates.dateOnly(DateTime.now());
  if (from == today && to == today) return _DatePreset.today;
  final week = AppDates.thisWeek(today);
  if (AppDates.day(from) == week.start && AppDates.day(to) == week.end) {
    return _DatePreset.week;
  }
  final monthStart = DateTime(today.year, today.month, 1);
  final monthEnd = DateTime(today.year, today.month + 1, 0);
  if (from == monthStart && to == monthEnd) return _DatePreset.month;
  return _DatePreset.custom;
}

class _DateChoice extends StatelessWidget {
  const _DateChoice({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : Colors.white,
        elevation: selected ? 1.5 : 0,
        shadowColor: AppColors.primary.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.line,
                width: selected ? 0 : 1,
              ),
              boxShadow: selected
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateSearchResult {
  const _DateSearchResult(this.start, this.end);

  final DateTime? start;
  final DateTime? end;
}

class _DateSearchSheet extends StatefulWidget {
  const _DateSearchSheet({required this.start, required this.end});

  final DateTime? start;
  final DateTime? end;

  @override
  State<_DateSearchSheet> createState() => _DateSearchSheetState();
}

class _DateSearchSheetState extends State<_DateSearchSheet> {
  late DateTime? _start = widget.start;
  late DateTime? _end = widget.end;

  Future<void> _pick(bool start) async {
    final picked = await pickDate(
      context,
      (start ? _start : _end) ?? DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = AppDates.dateOnly(picked);
      } else {
        _end = AppDates.dateOnly(picked);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final ordered = DateFilterBar.isOrdered(_start, _end);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Search by date',
              style: styles.titleLarge?.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose a start, an end, or both. Leave both empty to show every record.',
              style: styles.bodyMedium?.copyWith(
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            _DateField(label: 'From', value: _start, onTap: () => _pick(true)),
            const SizedBox(height: 12),
            _DateField(label: 'To', value: _end, onTap: () => _pick(false)),
            if (!ordered) ...[
              const SizedBox(height: 8),
              Text(
                'End date must be on or after the start date.',
                style: styles.bodySmall?.copyWith(color: AppColors.fail),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    _start = null;
                    _end = null;
                  }),
                  child: const Text('Clear'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: ordered
                      ? () => Navigator.pop(
                          context,
                          _DateSearchResult(_start, _end),
                        )
                      : null,
                  child: const Text('Search'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(
          value == null ? 'Any date' : AppDates.friendly(value!),
          style: TextStyle(
            color: value == null ? AppColors.muted : AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

List<({String title, String body})> routeTaskNotes(TaskView task) {
  final description = task.description?.trim();
  if (description == null || description.isEmpty) return const [];
  return [(title: 'Route notes', body: description)];
}

String? routeTaskNotePreview(TaskView task) {
  final items = routeTaskNotes(task);
  if (items.isEmpty) return null;
  return items.map((item) => item.body).join(' · ');
}

class RouteCardNotes extends StatelessWidget {
  const RouteCardNotes({
    super.key,
    required this.task,
    required this.expanded,
    this.contentIndent = 0,
  });

  final TaskView task;
  final bool expanded;
  final double contentIndent;

  @override
  Widget build(BuildContext context) {
    if (!expanded) {
      return RouteCardNotesBlock(task: task, topPadding: 4, contentIndent: contentIndent);
    }
    return RouteCardNotesBlock(
      task: task,
      topPadding: 8,
      contentIndent: contentIndent,
    );
  }
}

/// Full route remarks on route-tab cards (under shift/time).
class RouteCardNotesBlock extends StatelessWidget {
  const RouteCardNotesBlock({
    super.key,
    required this.task,
    this.topPadding = 6,
    this.contentIndent = 0,
  });

  final TaskView task;
  final double topPadding;
  final double contentIndent;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final items = routeTaskNotes(task);
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: topPadding, left: contentIndent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.notes_rounded,
                    size: 14,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].title,
                        style: styles.labelSmall?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].body,
                        style: styles.bodySmall?.copyWith(
                          color: AppColors.ink,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

Future<bool> confirmDelete(BuildContext context, String message) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return result == true;
}

Future<DateTime?> pickDate(BuildContext context, DateTime initial) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
  );
}
