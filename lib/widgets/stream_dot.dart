import 'package:flutter/material.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/weight_rules.dart';

class StreamLabel extends StatelessWidget {
  const StreamLabel(this.name, {super.key, this.dotSize = 12});

  final String name;
  final double dotSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: dotSize,
          height: dotSize,
          decoration: BoxDecoration(
            color: WasteStreams.byName(name).color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(name),
      ],
    );
  }
}

/// Colored waste-type chip for lists and forms.
class StreamChip extends StatelessWidget {
  const StreamChip({
    super.key,
    required this.name,
    this.selected = true,
    this.emptied = false,
    this.onTap,
  });

  final String name;
  final bool selected;
  /// Bin for this waste type is already collected / emptied.
  final bool emptied;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final stream = WasteStreams.byName(name);
    final color = stream.color;
    final Color bg;
    final Color border;
    if (emptied) {
      bg = AppColors.pass.withValues(alpha: 0.12);
      border = AppColors.pass.withValues(alpha: 0.55);
    } else if (selected) {
      bg = color.withValues(alpha: 0.14);
      border = color.withValues(alpha: 0.55);
    } else {
      bg = Colors.white;
      border = AppColors.line;
    }
    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: border,
          width: emptied || selected ? 1.4 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (emptied)
            const Icon(
              Icons.check_circle_rounded,
              size: 16,
              color: AppColors.pass,
            )
          else
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 7),
          Text(
            name,
            style: TextStyle(
              color: emptied ? AppColors.pass : AppColors.ink,
              fontWeight: emptied || selected
                  ? FontWeight.w700
                  : FontWeight.w500,
              fontSize: 13,
              decoration: emptied ? TextDecoration.lineThrough : null,
              decorationColor: AppColors.pass.withValues(alpha: 0.55),
            ),
          ),
          if (emptied) ...[
            const SizedBox(width: 6),
            Text(
              'Emptied',
              style: TextStyle(
                color: AppColors.pass.withValues(alpha: 0.95),
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ] else if (onTap != null && selected) ...[
            const SizedBox(width: 4),
            Icon(Icons.check_rounded, size: 16, color: color),
          ],
        ],
      ),
    );
    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: child,
      ),
    );
  }
}

class StreamWrap extends StatelessWidget {
  const StreamWrap({
    super.key,
    required this.streams,
    this.emptied = const {},
    this.showProgress = false,
  });

  final List<String> streams;
  final Set<String> emptied;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final doneCount = streams.where(emptied.contains).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showProgress && streams.isNotEmpty) ...[
          Text(
            doneCount == 0
                ? 'None emptied yet'
                : doneCount >= streams.length
                ? 'All emptied'
                : '$doneCount of ${streams.length} emptied',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: doneCount >= streams.length
                  ? AppColors.pass
                  : AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in streams)
              StreamChip(name: name, emptied: emptied.contains(name)),
          ],
        ),
      ],
    );
  }
}

class SegregationLine extends StatelessWidget {
  const SegregationLine({
    super.key,
    required this.stream,
    required this.entry,
    this.onRaise,
  });

  final String stream;
  final WeightEntry? entry;
  final VoidCallback? onRaise;

  @override
  Widget build(BuildContext context) {
    final recorded = entry != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: WasteStreams.byName(stream).color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(stream, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
          if (!recorded)
            const Text(
              'Not recorded',
              style: TextStyle(
                color: Colors.black45,
                fontStyle: FontStyle.italic,
              ),
            )
          else ...[
            Text(formatKilograms(entry!)),
            const SizedBox(width: 8),
            Text(
              entry!.result,
              style: TextStyle(
                color: entry!.result == 'Fail'
                    ? AppColors.fail
                    : AppColors.pass,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (recorded && entry!.result == 'Fail' && onRaise != null)
            TextButton(
              onPressed: onRaise,
              child: const Text('Raise inspection'),
            ),
        ],
      ),
    );
  }
}
