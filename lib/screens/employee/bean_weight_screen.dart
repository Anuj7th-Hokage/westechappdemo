import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/route_repository.dart';
import 'package:wastech_field/repository/task_repository.dart';
import 'package:wastech_field/repository/weight_repository.dart';
import 'package:wastech_field/screens/shared/qr_pick_screen.dart';
import 'package:wastech_field/services/photo_store.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/collection_breakdown.dart';
import 'package:wastech_field/utils/completed_bin_demo.dart';
import 'package:wastech_field/utils/toast.dart';
import 'package:wastech_field/utils/weight_rules.dart';
import 'package:wastech_field/widgets/common.dart';

/// Same collection form for every scanned bin: Wet + Dry, optional fields,
/// one optional photo at the end.
class BeanWeightScreen extends StatefulWidget {
  const BeanWeightScreen({
    super.key,
    required this.userId,
    required this.taskId,
    required this.binId,
    required this.binNo,
    required this.beanLabel,
    required this.beanStream,
    required this.requiredStreams,
    this.binAddress = '',
    this.existing,
    this.readOnly = false,
  });

  final int userId;
  final int taskId;
  final int binId;
  final String binNo;
  final String beanLabel;
  final String beanStream;
  final List<String> requiredStreams;

  /// Where this bin sits. Shown under the bin name.
  final String binAddress;

  /// When set (or loaded from DB), form shows previously submitted values.
  final WeightEntry? existing;
  final bool readOnly;

  @override
  State<BeanWeightScreen> createState() => _BeanWeightScreenState();
}

class _BeanWeightScreenState extends State<BeanWeightScreen> {
  final _weights = WeightRepository();
  final _tasks = TaskRepository();
  late final List<_Field> _fields;
  final List<String> _photoPaths = [];
  bool _saving = false;
  bool _loadingExisting = false;

  static const _photoSep = '|';

  @override
  void initState() {
    super.initState();
    _fields = [
      for (final label in CollectionCategories.all) _Field(label),
    ];
    for (final field in _fields) {
      field.controller.addListener(_onChanged);
    }
    final seed = widget.existing;
    if (seed != null) {
      _applyExisting(seed);
      if (widget.readOnly) _maybeApplyDemoDetail(seed);
    } else if (widget.readOnly) {
      _loadingExisting = true;
      _loadExisting();
    }
  }

  Future<void> _loadExisting() async {
    final saved = await _weights.forTask(widget.taskId);
    WeightEntry? match;
    for (final entry in saved) {
      if (entry.binId == widget.binId) {
        match = entry;
        break;
      }
    }
    if (match == null) {
      for (final entry in saved) {
        if (entry.stream == widget.beanStream) {
          match = entry;
          break;
        }
      }
    }
    if (!mounted) return;
    if (match != null) {
      _applyExisting(match);
      if (widget.readOnly) _maybeApplyDemoDetail(match);
    }
    setState(() => _loadingExisting = false);
  }

  void _maybeApplyDemoDetail(WeightEntry entry) {
    final raw = (entry.hazardousItem ?? '').trim();
    if (raw.startsWith('Nothing found')) return;
    final filled = _fields.any(
      (field) => field.controller.text.trim().isNotEmpty,
    );
    if (filled || _photoPaths.isNotEmpty) return;
    if (raw.isEmpty && !CompletedBinDemoDisplay.useDemoDetail(entry)) return;
    for (final field in _fields) {
      final kg = CompletedBinDemoDisplay.kgForBin(entry.binId, field.label);
      field.controller.text = kg.toStringAsFixed(1);
    }
    _photoPaths
      ..clear()
      ..add(CompletedBinDemoDisplay.demoPhotoPathFor(entry.binId));
  }

  void _applyExisting(WeightEntry entry) {
    final raw = (entry.hazardousItem ?? '').trim();
    final savedPhotos = _decodePhotos(
      entry.photoPath ?? CollectionBreakdown.firstPhoto(raw),
    );
    if (raw.isEmpty || raw.startsWith('Nothing found')) {
      if (savedPhotos.isNotEmpty) {
        _photoPaths
          ..clear()
          ..addAll(savedPhotos);
      }
      return;
    }
    final sums = CollectionBreakdown.totals(raw);
    for (final field in _fields) {
      final kg = sums[field.label] ?? 0;
      if (kg > 0) field.controller.text = kg.toStringAsFixed(1);
    }
    if (savedPhotos.isNotEmpty) {
      _photoPaths
        ..clear()
        ..addAll(savedPhotos);
    }
  }

  List<String> _decodePhotos(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    return raw
        .split(_photoSep)
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
  }

  String? _encodePhotos() {
    if (_photoPaths.isEmpty) return null;
    return _photoPaths.join(_photoSep);
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field.controller.removeListener(_onChanged);
      field.dispose();
    }
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  double _kgOf(String label) {
    for (final field in _fields) {
      if (field.label != label) continue;
      final kg = double.tryParse(field.controller.text.trim());
      if (kg != null && kg > 0) return kg;
    }
    return 0;
  }

  double get _wetKg => _kgOf(CollectionCategories.wet);

  double get _dryKg {
    var sum = 0.0;
    for (final label in CollectionCategories.dry) {
      sum += _kgOf(label);
    }
    return sum;
  }

  String get _binName {
    final named = widget.binNo.trim();
    if (named.isNotEmpty) return named;
    return widget.beanLabel.trim();
  }

  String get _binAddress {
    final address = widget.binAddress.trim();
    if (address.isEmpty || address == '—') return '';
    return address;
  }

  Future<void> _addPhoto() async {
    if (widget.readOnly) return;
    var shot = await PhotoStore.pick(ImageSource.camera);
    if (!mounted) return;
    if (shot.unavailable) {
      showToast(context, 'Camera unavailable. Choose a photo.');
      shot = await PhotoStore.pick(ImageSource.gallery);
    }
    if (shot.path != null) {
      setState(() => _photoPaths.add(shot.path!));
    }
  }

  void _removePhoto(int index) {
    if (widget.readOnly) return;
    if (index < 0 || index >= _photoPaths.length) return;
    setState(() => _photoPaths.removeAt(index));
  }

  Future<void> _openBeanQr() async {
    final task = await _tasks.getById(widget.taskId);
    if (task == null || !mounted) return;
    final stops = await RouteRepository().stopsFor(task.routeId);
    RouteStopView? stop;
    for (final item in stops) {
      if (item.binId == widget.binId) {
        stop = item;
        break;
      }
    }
    if (stop == null || !mounted) return;
    await Navigator.push<BinRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => QrPickScreen(
          title: _binName,
          bins: [stop!.toBin()],
          rejectMessage:
              'Wrong QR. Scan the shared bin QR (${CommonBinQr.value}).',
          requireScan: true,
          cameraOnly: true,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (widget.readOnly || _saving) return;
    final values = <String, double>{};
    for (final field in _fields) {
      final raw = field.controller.text.trim();
      var kg = 0.0;
      if (raw.isNotEmpty) {
        final parsed = double.tryParse(raw);
        if (parsed == null || parsed < 0) {
          showToast(context, 'Check ${field.label} quantity');
          return;
        }
        kg = parsed;
      }
      if (kg > 0) values[field.label] = kg;
    }
    final total = values.isEmpty
        ? 0.0
        : values.values.fold<double>(0, (sum, kg) => sum + kg);

    setState(() => _saving = true);
    try {
      final breakdown = values.isEmpty
          ? 'Nothing found · 0 kg'
          : values.entries
              .map(
                (entry) =>
                    '${entry.key} ${entry.value.toStringAsFixed(1)} kg',
              )
              .join(' · ');
      await _weights.upsert(
        WeightEntry(
          source: 'task',
          taskId: widget.taskId,
          binId: widget.binId,
          stream: widget.beanStream,
          entryMode: 'kilograms',
          kilograms: total,
          result: weightResult(
            stream: widget.beanStream,
            none: total <= 0,
            ewasteDryPoint: false,
          ),
          photoPath: _encodePhotos(),
          hazardousItem: breakdown,
          ewasteDryPoint: false,
          createdBy: widget.userId,
          createdAt: AppDates.stamp(DateTime.now()),
        ),
      );

      final saved = await _weights.forTask(widget.taskId);
      final have = saved.map((entry) => entry.stream).toSet();
      if (widget.requiredStreams.every(have.contains)) {
        await _tasks.setStatus(widget.taskId, 1);
      }
      if (!mounted) return;
      showToast(context, '$_binName submitted');
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted) showToast(context, 'Could not save');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final readOnly = widget.readOnly;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(_binName),
        centerTitle: false,
      ),
      body: _loadingExisting
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                _HeaderCard(
                  binName: _binName,
                  binAddress: _binAddress,
                  onTap: _openBeanQr,
                ),
                const SizedBox(height: 18),
                Text(
                  'Collected waste',
                  style: styles.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  readOnly
                      ? 'Quantities saved for this bin.'
                      : 'Fill what you collected. All fields and photo are optional.',
                  style: styles.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                _WeightTypeCard(
                  field: _fields.firstWhere(
                    (f) => f.label == CollectionCategories.wet,
                  ),
                  readOnly: readOnly,
                ),
                const SizedBox(height: 14),
                Text(
                  'Dry waste',
                  style: styles.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Plastic, Cardboard, Thermocol, and Other',
                  style: styles.bodySmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                for (final label in CollectionCategories.dry) ...[
                  _WeightTypeCard(
                    field: _fields.firstWhere((f) => f.label == label),
                    readOnly: readOnly,
                  ),
                  const SizedBox(height: 10),
                ],
                _PhotoCard(
                  photoPaths: _photoPaths,
                  readOnly: readOnly,
                  onAdd: _addPhoto,
                  onRemove: _removePhoto,
                ),
                const SizedBox(height: 10),
                _TotalsCard(wetKg: _wetKg, dryKg: _dryKg),
              ],
            ),
      bottomNavigationBar: readOnly
          ? null
          : Material(
              color: Colors.white,
              elevation: 8,
              shadowColor: Colors.black26,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: FilledButton(
                    onPressed: _saving ? null : _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      _saving ? 'Saving…' : 'Submit weights',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.binName,
    required this.binAddress,
    this.onTap,
  });

  final String binName;
  final String binAddress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Name',
                      style: styles.labelMedium?.copyWith(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      binName,
                      style: styles.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (binAddress.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Address',
                        style: styles.labelMedium?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        binAddress,
                        style: styles.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeightTypeCard extends StatelessWidget {
  const _WeightTypeCard({
    required this.field,
    this.readOnly = false,
  });

  final _Field field;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.label,
            style: styles.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: field.controller,
            readOnly: readOnly,
            enableInteractiveSelection: !readOnly,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            style: styles.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
            decoration: InputDecoration(
              hintText: '0.0',
              hintStyle: styles.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.line,
              ),
              suffixText: 'kg',
              suffixStyle: styles.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
              filled: true,
              fillColor: AppColors.canvas,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: readOnly ? AppColors.line : AppColors.primary,
                  width: readOnly ? 1 : 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.photoPaths,
    required this.onAdd,
    required this.onRemove,
    this.readOnly = false,
  });

  final List<String> photoPaths;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final hasPhotos = photoPaths.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Photos',
            style: styles.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Optional — add as many photos as you need',
            style: styles.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          if (hasPhotos)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < photoPaths.length; i++)
                  SizedBox(
                    width: 104,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        PhotoBox(
                          path: photoPaths[i],
                          height: 104,
                          label: 'Photo ${i + 1}',
                        ),
                        if (!readOnly)
                          Positioned(
                            top: -6,
                            right: -6,
                            child: Material(
                              color: Colors.black87,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => onRemove(i),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            )
          else
            Container(
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Text(
                'No photos yet',
                style: styles.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            ),
          if (!readOnly) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(hasPhotos ? 'Add another photo' : 'Add photo'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.wetKg, required this.dryKg});

  final double wetKg;
  final double dryKg;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.selection,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          _TotalRow(label: 'Wet Waste', kg: wetKg, styles: styles),
          const SizedBox(height: 8),
          Divider(height: 1, color: AppColors.line.withValues(alpha: 0.9)),
          const SizedBox(height: 8),
          _TotalRow(label: 'Dry Waste', kg: dryKg, styles: styles),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Plastic, Cardboard, Thermocol, and Other',
              style: styles.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.kg,
    required this.styles,
  });

  final String label;
  final double kg;
  final TextTheme styles;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: styles.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        ),
        const Spacer(),
        Text(
          '${kg.toStringAsFixed(1)} kg',
          style: styles.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _Field {
  _Field(this.label);

  final String label;
  final controller = TextEditingController();

  void dispose() => controller.dispose();
}
