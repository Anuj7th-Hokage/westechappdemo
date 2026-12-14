import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/toast.dart';

class QrPickScreen extends StatefulWidget {
  const QrPickScreen({
    super.key,
    required this.title,
    required this.bins,
    required this.rejectMessage,
    this.hint =
        'Scan the bin you are emptying. Weight is only for that bin.',
    this.requireScan = false,
    /// When true, show only the camera (no titled pick list UI).
    this.cameraOnly = false,
  });

  final String title;
  final List<BinRecord> bins;
  final String rejectMessage;
  final String hint;
  /// When true, Record waste opens only after a successful QR scan.
  final bool requireScan;
  final bool cameraOnly;

  @override
  State<QrPickScreen> createState() => _QrPickScreenState();
}

class _QrPickScreenState extends State<QrPickScreen> {
  bool _handled = false;
  DateTime? _lastReject;
  bool _cameraFailed = false;

  void _accept(BinRecord bin) {
    if (_handled) return;
    _handled = true;
    Navigator.pop(context, bin);
  }

  void _reject() {
    final now = DateTime.now();
    if (_lastReject != null &&
        now.difference(_lastReject!) < const Duration(seconds: 2)) {
      return;
    }
    _lastReject = now;
    showToast(context, widget.rejectMessage);
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final raw = capture.barcodes
        .map((code) => code.rawValue?.trim())
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .firstOrNull;
    if (raw == null) return;
    // Shared QR (WASTECH-BIN-QR) matches any bin on this pick list.
    final common = raw == CommonBinQr.value;
    for (final bin in widget.bins) {
      if (common || bin.qrCode == raw || bin.binNo == raw) {
        _accept(bin);
        return;
      }
    }
    _reject();
  }

  void _onListTap(BinRecord bin) {
    if (widget.requireScan) {
      showToast(context, 'Scan the bin QR first');
      return;
    }
    _accept(bin);
  }

  Widget _camera() {
    if (_cameraFailed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            widget.requireScan || widget.cameraOnly
                ? 'Camera needed. Scan the bin QR to continue.'
                : 'Camera unavailable',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.muted,
            ),
          ),
        ),
      );
    }
    return MobileScanner(
      onDetect: _onDetect,
      errorBuilder: (context, error) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_cameraFailed) {
            setState(() => _cameraFailed = true);
          }
        });
        return const Center(child: Text('Camera unavailable'));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Camera-only: open scanner immediately — no intermediate pick UI.
    if (widget.cameraOnly) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            _camera(),
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final styles = Theme.of(context).textTheme;
    final requireScan = widget.requireScan;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 260, child: _camera()),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  requireScan ? 'Scan the bin' : 'Empty this bin',
                  style: styles.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  requireScan
                      ? 'Scan QR first. Then enter the weight.'
                      : widget.hint,
                  style: styles.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                Text(
                  requireScan ? 'Bins for this job' : 'Bins on your route',
                  style: styles.labelLarge?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: widget.bins.isEmpty
                ? const Center(child: Text('No bins on your route'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: widget.bins.length,
                    itemBuilder: (context, index) {
                      final bin = widget.bins[index];
                      return Card(
                        child: ListTile(
                          title: Text(
                            bin.binNo,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: bin.locationText.isEmpty
                              ? null
                              : Text(
                                  bin.locationText,
                                  style: styles.bodySmall?.copyWith(
                                    color: AppColors.muted,
                                  ),
                                ),
                          trailing: Icon(
                            requireScan
                                ? Icons.qr_code_scanner_rounded
                                : Icons.qr_code_2_rounded,
                            color: requireScan ? AppColors.muted : null,
                          ),
                          onTap: () => _onListTap(bin),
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
