import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/bin_repository.dart';
import 'package:wastech_field/repository/inspection_repository.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/screens/shared/qr_pick_screen.dart';
import 'package:wastech_field/services/photo_store.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/toast.dart';
import 'package:wastech_field/widgets/common.dart';

class InspectionFormScreen extends StatefulWidget {
  const InspectionFormScreen({
    super.key,
    this.inspectionId,
    this.lockedBinId,
    this.lockedStream,
    this.sourceWeightEntryId,
  });

  final int? inspectionId;
  final int? lockedBinId;
  final String? lockedStream;
  final int? sourceWeightEntryId;

  @override
  State<InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState extends State<InspectionFormScreen> {
  final _instructions = TextEditingController();
  final _inspections = InspectionRepository();
  List<BinRecord> _bins = [];
  List<AppUser> _handlers = [];
  int? _binId;
  String? _stream;
  String? _title;
  int? _driverId;
  int? _handler1;
  int? _handler2;
  int? _handler3;
  String? _photoPath;
  int? _sourceId;
  bool _lockBin = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _binId = widget.lockedBinId;
    _stream = widget.lockedStream;
    _sourceId = widget.sourceWeightEntryId;
    _lockBin = widget.lockedBinId != null;
    _load();
  }

  @override
  void dispose() {
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final bins = await BinRepository().all();
    final handlers = await UserRepository().byRoles(const [
      'handler',
      'bin_handler',
    ]);
    InspectionView? existing;
    if (widget.inspectionId != null) {
      existing = await _inspections.getById(widget.inspectionId!);
    }
    if (!mounted) return;
    setState(() {
      _bins = bins;
      _handlers = handlers;
      if (existing != null) {
        _binId = existing.binId;
        _stream = existing.stream;
        _title = existing.title;
        _instructions.text = existing.instructions ?? '';
        _driverId = existing.handler1Id;
        _handler1 = existing.handler1Id;
        _handler2 = existing.handler2Id;
        _handler3 = existing.handler3Id;
        _photoPath = existing.beforeImagePath;
        _sourceId = existing.sourceWeightEntryId;
        _lockBin = existing.sourceWeightEntryId != null;
      }
      _loading = false;
    });
  }

  Future<void> _scan() async {
    final picked = await Navigator.push<BinRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => QrPickScreen(
          title: 'Scan Bin',
          bins: _bins,
          rejectMessage: 'Unknown bin',
        ),
      ),
    );
    if (picked != null) setState(() => _binId = picked.id);
  }

  Future<void> _photo() async {
    var shot = await PhotoStore.pick(ImageSource.camera);
    if (!mounted) return;
    if (shot.unavailable) {
      showToast(context, 'Camera unavailable. Choose a photo.');
      shot = await PhotoStore.pick(ImageSource.gallery);
    }
    if (shot.path != null) setState(() => _photoPath = shot.path);
  }

  Future<void> _save() async {
    if (_binId == null) {
      showToast(context, 'Select a dustbin');
      return;
    }
    if (_title == null) {
      showToast(context, 'Select a title');
      return;
    }
    if (_handler1 == null) {
      showToast(context, 'Please select a Handler');
      return;
    }
    _driverId = _handler1;
    final user = context.read<SessionController>().user;
    if (user == null) return;
    setState(() => _saving = true);
    final instructions = _instructions.text.trim();
    if (widget.inspectionId == null) {
      final now = DateTime.now();
      await _inspections.create(
        binId: _binId!,
        stream: _stream,
        title: _title!,
        instructions: instructions.isEmpty ? null : instructions,
        inspectionDate: AppDates.day(now),
        inspectionTime: AppDates.time(now),
        driverId: _driverId!,
        handler1Id: _handler1!,
        handler2Id: _handler2,
        handler3Id: _handler3,
        createdBy: user.id,
        beforeImagePath: _photoPath,
        sourceWeightEntryId: _sourceId,
      );
    } else {
      await _inspections.update(
        id: widget.inspectionId!,
        binId: _binId!,
        stream: _stream,
        title: _title!,
        instructions: instructions.isEmpty ? null : instructions,
        driverId: _driverId!,
        handler1Id: _handler1!,
        handler2Id: _handler2,
        handler3Id: _handler3,
        beforeImagePath: _photoPath,
      );
    }
    if (!mounted) return;
    bumpLists(context);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.inspectionId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit Complaint' : 'Add Complaint'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(child: _binField()),
                    if (!_lockBin)
                      IconButton(
                        onPressed: _scan,
                        icon: const Icon(Icons.qr_code_scanner),
                      ),
                  ],
                ),
                _titleField(),
                TextField(
                  controller: _instructions,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Instructions'),
                ),
                const SizedBox(height: 12),
                UserDropdown(
                  label: 'Handler',
                  value: _handler1,
                  users: _handlers,
                  onChanged: (value) => setState(() {
                    _handler1 = value;
                    _driverId = value;
                    _handler2 = null;
                    _handler3 = null;
                  }),
                ),
                OutlinedButton.icon(
                  onPressed: _photo,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Before photo'),
                ),
                if (_photoPath != null) ...[
                  const SizedBox(height: 8),
                  PhotoBox(
                    path: _photoPath,
                    height: 140,
                    label: 'Before photo',
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Save'),
                ),
              ],
            ),
    );
  }

  Widget _binField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Dustbin',
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            isExpanded: true,
            isDense: true,
            value: _bins.any((bin) => bin.id == _binId) ? _binId : null,
            hint: const Text('Select'),
            items: [
              for (final bin in _bins)
                DropdownMenuItem(
                  value: bin.id,
                  child: Text(
                    bin.locationText.trim().isEmpty
                        ? bin.binNo
                        : '${bin.locationText.trim()} · ${bin.binNo}',
                  ),
                ),
            ],
            onChanged: _lockBin
                ? null
                : (value) => setState(() => _binId = value),
          ),
        ),
      ),
    );
  }

  Widget _titleField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Title',
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            isDense: true,
            value: _title,
            hint: const Text('Select'),
            items: [
              for (final title in WasteStreams.inspectionTitles)
                DropdownMenuItem(value: title, child: Text(title)),
            ],
            onChanged: (value) => setState(() => _title = value),
          ),
        ),
      ),
    );
  }
}
