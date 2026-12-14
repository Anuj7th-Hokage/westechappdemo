import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/bin_alert_repository.dart';
import 'package:wastech_field/repository/task_repository.dart';
import 'package:wastech_field/repository/weight_repository.dart';
import 'package:wastech_field/services/photo_store.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/toast.dart';
import 'package:wastech_field/utils/weight_rules.dart';
import 'package:wastech_field/widgets/common.dart';

class WasteWeightCategory extends StatefulWidget {
  const WasteWeightCategory({
    super.key,
    required this.userId,
    required this.binId,
    required this.binNo,
    required this.streams,
    required this.source,
    this.requiredStreams,
    this.lockedBinStream,
    this.binAlertId,
    this.taskId,
  });

  final int userId;
  final int binId;
  final String binNo;
  final List<String> streams;
  final String source;
  /// All waste types needed before the route can finish.
  final List<String>? requiredStreams;
  /// Scanned bin waste type — entry is only for this type.
  final String? lockedBinStream;
  final int? binAlertId;
  final int? taskId;

  @override
  State<WasteWeightCategory> createState() => _WasteWeightCategoryState();
}

class _StreamForm {
  _StreamForm(this.stream);

  final String stream;
  final kilograms = TextEditingController();
  final item = TextEditingController();
  final container = TextEditingController();
  bool none = false;
  bool ewasteDryPoint = false;
  String? photoPath;
  DateTime? storedOn;
  String? scrapMaterial;
  WeightEntry? existing;

  void dispose() {
    kilograms.dispose();
    item.dispose();
    container.dispose();
  }

  void apply(WeightEntry entry) {
    existing = entry;
    none = entry.entryMode == 'none';
    if (entry.kilograms != null) {
      kilograms.text = entry.kilograms!.toStringAsFixed(1);
    }
    photoPath = entry.photoPath;
    item.text = entry.hazardousItem ?? '';
    container.text = entry.containerLabel ?? '';
    storedOn = entry.storedOnDate == null
        ? null
        : AppDates.parseDay(entry.storedOnDate!);
    ewasteDryPoint = entry.ewasteDryPoint;
    scrapMaterial = entry.scrapMaterial;
  }

  bool get complete {
    if (none) return true;
    final kg = double.tryParse(kilograms.text.trim());
    if (kg == null || kg <= 0) return false;
    if (photoPath == null || photoPath!.isEmpty) return false;
    if (stream == 'Hazardous') {
      if (item.text.trim().isEmpty) return false;
      if (container.text.trim().isEmpty) return false;
      if (storedOn == null) return false;
    }
    if (stream == 'Scrap' &&
        (scrapMaterial == null || scrapMaterial!.isEmpty)) {
      return false;
    }
    return true;
  }

  bool get dateTooOld {
    if (none || stream != 'Hazardous' || storedOn == null) return false;
    return storedOnDateTooOld(storedOn!, DateTime.now());
  }

  WeightEntry toEntry({
    required int userId,
    required int binId,
    required String source,
    required int? binAlertId,
    required int? taskId,
  }) {
    final kg = double.tryParse(kilograms.text.trim());
    return WeightEntry(
      source: source,
      binAlertId: binAlertId,
      taskId: taskId,
      binId: binId,
      stream: stream,
      entryMode: none ? 'none' : 'kilograms',
      kilograms: none ? null : kg,
      result: weightResult(
        stream: stream,
        none: none,
        ewasteDryPoint: ewasteDryPoint,
      ),
      photoPath: none ? null : photoPath,
      hazardousItem: none || stream != 'Hazardous' ? null : item.text.trim(),
      containerLabel: none || stream != 'Hazardous'
          ? null
          : container.text.trim(),
      storedOnDate: none || stream != 'Hazardous' || storedOn == null
          ? null
          : AppDates.day(storedOn!),
      ewasteDryPoint: !none && stream == 'E-Waste' && ewasteDryPoint,
      scrapMaterial: none || stream != 'Scrap' ? null : scrapMaterial,
      createdBy: userId,
      createdAt: AppDates.stamp(DateTime.now()),
    );
  }
}

class _WasteWeightCategoryState extends State<WasteWeightCategory> {
  final _weights = WeightRepository();
  final _tasks = TaskRepository();
  final _alerts = BinAlertRepository();
  late final List<_StreamForm> _rows;
  bool _ready = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _rows = [for (final stream in widget.streams) _StreamForm(stream)];
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _prepare() async {
    final session = context.read<SessionController>();
    await session.refreshAttendance();
    if (!mounted) return;
    if (!session.isOnDuty) {
      showToast(context, 'Please Sign In first');
      Navigator.pop(context);
      return;
    }
    if (widget.source == 'task' && widget.taskId != null) {
      final saved = await _weights.forTask(widget.taskId!);
      for (final row in _rows) {
        for (final entry in saved) {
          if (entry.stream == row.stream) row.apply(entry);
        }
      }
    }
    if (!mounted) return;
    setState(() => _ready = true);
  }

  Future<void> _photo(_StreamForm row) async {
    var shot = await PhotoStore.pick(ImageSource.camera);
    if (!mounted) return;
    if (shot.unavailable) {
      showToast(context, 'Camera unavailable. Choose a photo.');
      shot = await PhotoStore.pick(ImageSource.gallery);
    }
    if (shot.path != null) setState(() => row.photoPath = shot.path);
  }

  Future<void> _save() async {
    if (_saving || !_ready) return;
    if (_rows.any((row) => row.dateTooOld)) {
      showToast(context, 'Stored-on date cannot be older than 90 days.');
      return;
    }
    setState(() => _saving = true);
    var failed = false;
    String? missing;
    try {
      for (final row in _rows) {
        if (!row.complete) {
          if (row.existing == null) missing ??= row.stream;
          continue;
        }
        final saved = await _weights.upsert(
          row.toEntry(
            userId: widget.userId,
            binId: widget.binId,
            source: widget.source,
            binAlertId: widget.binAlertId,
            taskId: widget.taskId,
          ),
        );
        row.existing = saved;
      }
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    if (failed) {
      showToast(context, 'Could not save');
      return;
    }
    if (missing != null) {
      showToast(context, '$missing is not recorded');
      return;
    }

    if (widget.source == 'task' && widget.taskId != null) {
      final needed = widget.requiredStreams ?? widget.streams;
      final saved = await _weights.forTask(widget.taskId!);
      final have = saved.map((entry) => entry.stream).toSet();
      if (!needed.every(have.contains)) {
        final pending = needed.firstWhere((stream) => !have.contains(stream));
        if (!mounted) return;
        showToast(
          context,
          'Saved ${widget.lockedBinStream ?? widget.streams.first}. Next collect $pending.',
        );
        bumpLists(context);
        Navigator.pop(context, true);
        return;
      }
      await _tasks.setStatus(widget.taskId!, 1);
      if (!mounted) return;
      showToast(context, 'Collection done');
    } else if (widget.binAlertId != null) {
      await _alerts.markEmptied(widget.binAlertId!);
    }
    if (!mounted) return;
    bumpLists(context);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final locked = widget.lockedBinStream;
    return Scaffold(
      appBar: AppBar(title: const Text('Record waste')),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text(
                  widget.binNo,
                  style: styles.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  locked == null
                      ? 'How much waste did you collect?'
                      : 'This bin only · $locked',
                  style: styles.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                for (final row in _rows) _card(row),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: _ready && !_saving ? _save : null,
            child: const Text('Save'),
          ),
        ),
      ),
    );
  }

  Widget _card(_StreamForm row) {
    final disabled = row.none;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (row.existing != null)
              Text(
                'Saved ${row.existing!.result}',
                style: const TextStyle(color: Colors.black54),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('No waste'),
              value: row.none,
              onChanged: (value) => setState(() => row.none = value),
            ),
            Opacity(
              opacity: disabled ? 0.45 : 1,
              child: IgnorePointer(
                ignoring: disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: row.kilograms,
                      enabled: !disabled,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Collected (kg)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _photo(row),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Photo'),
                    ),
                    if (row.photoPath != null) ...[
                      const SizedBox(height: 8),
                      PhotoBox(
                        path: row.photoPath,
                        height: 120,
                        label: 'Waste photo',
                      ),
                    ],
                    if (row.stream == 'Hazardous') ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: row.item,
                        enabled: !disabled,
                        decoration: const InputDecoration(labelText: 'Item'),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: row.container,
                        enabled: !disabled,
                        decoration: const InputDecoration(
                          labelText: 'Container label',
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () async {
                          final picked = await pickDate(
                            context,
                            row.storedOn ?? DateTime.now(),
                          );
                          if (picked != null) {
                            setState(() => row.storedOn = picked);
                          }
                        },
                        child: Text(
                          row.storedOn == null
                              ? 'Stored-on date'
                              : AppDates.day(row.storedOn!),
                        ),
                      ),
                    ],
                    if (row.stream == 'E-Waste')
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: row.ewasteDryPoint,
                        title: const Text(
                          'Kept in the dry labeled point, not with scrap.',
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: disabled
                            ? null
                            : (value) => setState(
                                () => row.ewasteDryPoint = value ?? false,
                              ),
                      ),
                    if (row.stream == 'Scrap')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Material',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              isDense: true,
                              value: row.scrapMaterial,
                              hint: const Text('Select'),
                              items: [
                                for (final material
                                    in WasteStreams.scrapMaterials)
                                  DropdownMenuItem(
                                    value: material,
                                    child: Text(material),
                                  ),
                              ],
                              onChanged: disabled
                                  ? null
                                  : (value) => setState(
                                      () => row.scrapMaterial = value,
                                    ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
