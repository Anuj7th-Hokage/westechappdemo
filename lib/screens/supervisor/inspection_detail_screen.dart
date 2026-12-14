import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/inspection_repository.dart';
import 'package:wastech_field/services/photo_store.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/duty.dart';
import 'package:wastech_field/utils/toast.dart';
import 'package:wastech_field/widgets/common.dart';

class InspectionDetailScreen extends StatefulWidget {
  const InspectionDetailScreen({
    super.key,
    required this.inspectionId,
    required this.employee,
  });

  final int inspectionId;
  final bool employee;

  @override
  State<InspectionDetailScreen> createState() => _InspectionDetailScreenState();
}

class _InspectionDetailScreenState extends State<InspectionDetailScreen> {
  final _repo = InspectionRepository();
  final _remark = TextEditingController();
  InspectionView? _item;
  String? _afterPath;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _remark.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final item = await _repo.getById(widget.inspectionId);
    if (!mounted) return;
    setState(() {
      _item = item;
      _loading = false;
    });
  }

  Future<void> _photo() async {
    var shot = await PhotoStore.pick(ImageSource.camera);
    if (!mounted) return;
    if (shot.unavailable) {
      showToast(context, 'Camera unavailable. Choose a photo.');
      shot = await PhotoStore.pick(ImageSource.gallery);
    }
    if (shot.path != null) setState(() => _afterPath = shot.path);
  }

  Future<void> _resolve() async {
    if (!await requireSignedIn(context) || !mounted) return;
    if (_remark.text.trim().isEmpty) {
      showToast(context, 'Work resolution details');
      return;
    }
    if (_afterPath == null) {
      showToast(context, 'Photo is required');
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    await _repo.close(
      id: widget.inspectionId,
      remark: _remark.text.trim(),
      afterImage: _afterPath!,
      completeDate: AppDates.day(now),
      completeTime: AppDates.time(now),
    );
    if (!mounted) return;
    bumpLists(context);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    return Scaffold(
      appBar: AppBar(title: Text(item?.title ?? 'Complaint')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : item == null
          ? const NoData()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  item.binNo,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(item.instructions ?? '—'),
                const SizedBox(height: 12),
                const Text('Before'),
                const SizedBox(height: 6),
                PhotoBox(path: item.beforeImagePath, label: 'Before photo'),
                const SizedBox(height: 12),
                if (!item.isClosed && !widget.employee)
                  Text(
                    item.proofRemark == null || item.proofRemark!.isEmpty
                        ? 'Pending'
                        : item.proofRemark!,
                  ),
                if (item.isClosed) ...[
                  const Text('After'),
                  const SizedBox(height: 6),
                  PhotoBox(path: item.afterImagePath, label: 'After photo'),
                  const SizedBox(height: 12),
                  Text(
                    'Start: ${item.startDate ?? '—'} ${item.startTime ?? ''}'
                        .trim(),
                  ),
                  Text(
                    'End: ${item.completeDate ?? '—'} ${item.completeTime ?? ''}'
                        .trim(),
                  ),
                  const SizedBox(height: 8),
                  Text('Details : ${item.proofRemark ?? ''}'),
                ],
                if (!item.isClosed && widget.employee) ...[
                  TextField(
                    controller: _remark,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Work resolution details',
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _photo,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('After photo'),
                  ),
                  if (_afterPath != null) ...[
                    const SizedBox(height: 8),
                    PhotoBox(
                      path: _afterPath,
                      height: 140,
                      label: 'After photo',
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _saving ? null : _resolve,
                    child: const Text('Resolve'),
                  ),
                ],
              ],
            ),
    );
  }
}
