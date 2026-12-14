import 'package:flutter/material.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/bin_repository.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/widgets/common.dart';

class OfflineBinsScreen extends StatefulWidget {
  const OfflineBinsScreen({super.key});

  @override
  State<OfflineBinsScreen> createState() => _OfflineBinsScreenState();
}

class _OfflineBinsScreenState extends State<OfflineBinsScreen> {
  final _repo = BinRepository();
  late final ListRefreshBinding _binding;
  List<BinRecord> _rows = [];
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
    final rows = await _repo.offline();
    if (!mounted || gen != _gen) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Offline Bins')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
          ? const NoData()
          : ListView.builder(
              padding: listPadding,
              itemCount: _rows.length,
              itemBuilder: (context, index) {
                final bin = _rows[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                bin.binNo,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const StatusChip(
                              label: 'Offline',
                              color: AppColors.pending,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('Type: ${bin.binType}'),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
