import 'package:flutter/material.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/collection_breakdown.dart';

/// Static Finish-tab routes for 13 Dec 2026.
/// Fields match a route completed through the weight form:
/// route, shift, supervisor, handler, and one weighed bin record per stop.
const dec13FinishDummies = <FinishDummyRoute>[
  FinishDummyRoute(
    name: 'Terminal Loop A',
    note: 'Terminal Loop A fully weighed and closed on 13 Dec.',
    window: '10:00 AM – 12:00 PM',
    supervisor: 'Ravi Kumar',
    handler: 'Suresh Patel',
    bins: [
      FinishDummyBin(
        placeName: 'T1 Canteen',
        binNo: 'BIN-W-001',
        kilograms: 36.8,
        breakdown:
            'Food waste 14.2 kg · Liquid waste 6.8 kg · Organic wet 11.5 kg · Other wet 4.3 kg',
      ),
      FinishDummyBin(
        placeName: 'Main Entrance',
        binNo: 'BIN-D-002',
        kilograms: 28.4,
        breakdown:
            'Plastic 12.0 kg · Thermocol 4.6 kg · Paper 8.2 kg · Other dry 3.6 kg',
      ),
      FinishDummyBin(
        placeName: 'Staff Canteen',
        binNo: 'BIN-S-003',
        kilograms: 9.1,
        breakdown:
            'Sanitary pads 3.2 kg · Diapers 2.4 kg · Medical sanitary 2.1 kg · Other sanitary 1.4 kg',
      ),
      FinishDummyBin(
        placeName: 'Security Gate',
        binNo: 'BIN-W-008',
        kilograms: 22.6,
        breakdown:
            'Food waste 9.4 kg · Liquid waste 4.1 kg · Organic wet 6.3 kg · Other wet 2.8 kg',
      ),
    ],
  ),
  FinishDummyRoute(
    name: 'Cargo & Apron',
    note: 'Cargo and apron bins weighed and closed on 13 Dec.',
    window: '12:00 PM – 02:00 PM',
    supervisor: 'Ravi Kumar',
    handler: 'Anil Reddy',
    bins: [
      FinishDummyBin(
        placeName: 'Cargo Office',
        binNo: 'BIN-D-009',
        kilograms: 18.7,
        breakdown:
            'Plastic 7.2 kg · Thermocol 2.1 kg · Paper 6.4 kg · Other dry 3.0 kg',
      ),
      FinishDummyBin(
        placeName: 'Vehicle Service Area',
        binNo: 'BIN-SC-004',
        kilograms: 11.5,
        breakdown:
            'Isolation waste 4.2 kg · Contaminated linen 3.1 kg · Care packaging 2.6 kg · Other special care 1.6 kg',
      ),
      FinishDummyBin(
        placeName: 'Cargo Warehouse',
        binNo: 'BIN-H-005',
        kilograms: 7.8,
        breakdown:
            'Chemicals 2.4 kg · Oils & solvents 2.1 kg · Batteries 1.8 kg · Other hazardous 1.5 kg',
      ),
      FinishDummyBin(
        placeName: 'Loading Bay',
        binNo: 'BIN-E-006',
        kilograms: 14.2,
        breakdown:
            'Cables 4.6 kg · Circuit boards 3.8 kg · Gadgets 4.1 kg · Other e-waste 1.7 kg',
      ),
    ],
  ),
  FinishDummyRoute(
    name: 'Waste Yard Circuit',
    note: 'Waste yard circuit fully weighed and closed on 13 Dec.',
    window: '02:00 PM – 04:00 PM',
    supervisor: 'Ravi Kumar',
    handler: 'Suresh Patel',
    bins: [
      FinishDummyBin(
        placeName: 'Waste Yard',
        binNo: 'BIN-R-007',
        kilograms: 55.0,
        breakdown:
            'Metal 28.0 kg · Clean cardboard 12.5 kg · Wooden pallets 9.0 kg · Clean plastic 5.5 kg',
      ),
      FinishDummyBin(
        placeName: 'Maintenance Workshop',
        binNo: 'BIN-SC-012',
        kilograms: 8.4,
        breakdown:
            'Isolation waste 2.6 kg · Contaminated linen 2.2 kg · Care packaging 2.1 kg · Other special care 1.5 kg',
      ),
      FinishDummyBin(
        placeName: 'Staff Residential Block A',
        binNo: 'BIN-S-010',
        kilograms: 6.9,
        breakdown:
            'Sanitary pads 2.1 kg · Diapers 1.8 kg · Medical sanitary 1.7 kg · Other sanitary 1.3 kg',
      ),
      FinishDummyBin(
        placeName: 'Central Garden',
        binNo: 'BIN-H-011',
        kilograms: 12.3,
        breakdown:
            'Chemicals 4.1 kg · Oils & solvents 3.4 kg · Batteries 2.6 kg · Other hazardous 2.2 kg',
      ),
    ],
  ),
  FinishDummyRoute(
    name: 'Terminal Loop A',
    note: 'Second terminal loop closed after the afternoon pass.',
    window: '04:00 PM – 06:00 PM',
    supervisor: 'Ravi Kumar',
    handler: 'Anil Reddy',
    bins: [
      FinishDummyBin(
        placeName: 'T1 Canteen',
        binNo: 'BIN-W-001',
        kilograms: 31.2,
        breakdown:
            'Food waste 12.0 kg · Liquid waste 5.6 kg · Organic wet 9.1 kg · Other wet 4.5 kg',
      ),
      FinishDummyBin(
        placeName: 'Main Entrance',
        binNo: 'BIN-D-002',
        kilograms: 19.5,
        breakdown:
            'Plastic 8.1 kg · Thermocol 2.4 kg · Paper 6.2 kg · Other dry 2.8 kg',
      ),
      FinishDummyBin(
        placeName: 'Staff Canteen',
        binNo: 'BIN-S-003',
        kilograms: 7.4,
        breakdown:
            'Sanitary pads 2.6 kg · Diapers 1.9 kg · Medical sanitary 1.6 kg · Other sanitary 1.3 kg',
      ),
      FinishDummyBin(
        placeName: 'Security Gate',
        binNo: 'BIN-W-008',
        kilograms: 17.8,
        breakdown:
            'Food waste 7.2 kg · Liquid waste 3.1 kg · Organic wet 5.0 kg · Other wet 2.5 kg',
      ),
    ],
  ),
];

class FinishDummyBin {
  const FinishDummyBin({
    required this.placeName,
    required this.binNo,
    required this.kilograms,
    required this.breakdown,
  });

  final String placeName;
  final String binNo;
  final double kilograms;
  final String breakdown;

  Map<String, double> get fields => CollectionBreakdown.totals(breakdown);
}

class FinishDummyRoute {
  const FinishDummyRoute({
    required this.name,
    required this.note,
    required this.window,
    required this.supervisor,
    required this.handler,
    required this.bins,
  });

  final String name;
  final String note;
  final String window;
  final String supervisor;
  final String handler;
  final List<FinishDummyBin> bins;
}

class FinishDummyCard extends StatefulWidget {
  const FinishDummyCard({super.key, required this.route});

  final FinishDummyRoute route;

  @override
  State<FinishDummyCard> createState() => _FinishDummyCardState();
}

class _FinishDummyCardState extends State<FinishDummyCard> {
  bool _open = false;

  void _view() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FinishDummyDetailScreen(route: widget.route),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final route = widget.route;
    final total = route.bins.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _view,
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE7F6EE),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: AppColors.pass,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  route.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: styles.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '13 Dec 2026',
                                  style: styles.labelSmall?.copyWith(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 10, right: 2),
                    child: Text(
                      '$total out of $total',
                      style: styles.labelSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: _open ? 'Hide bins' : 'Show bins',
                    onPressed: () => setState(() => _open = !_open),
                    icon: Icon(
                      _open
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      route.window,
                      style: styles.labelSmall?.copyWith(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      route.handler,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.labelSmall?.copyWith(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                route.note,
                style: styles.bodySmall?.copyWith(
                  color: AppColors.ink,
                  height: 1.3,
                ),
              ),
              if (_open) ...[
                const SizedBox(height: 10),
                for (var i = 0; i < route.bins.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _FinishBinFields(
                    bin: route.bins[i],
                    color: AppColors.canvas,
                  ),
                ],
              ],
              const SizedBox(height: 8),
              const Divider(height: 1, color: AppColors.line),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _view,
                  icon: const Icon(Icons.info_outline_rounded, size: 18),
                  label: const Text('View'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FinishDummyDetailScreen extends StatelessWidget {
  const FinishDummyDetailScreen({super.key, required this.route});

  final FinishDummyRoute route;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: Text(route.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Text(
            route.window,
            style: styles.bodyMedium?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Handler: ${route.handler}',
            style: styles.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          for (final bin in route.bins) ...[
            _FinishBinFields(bin: bin),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _FinishBinFields extends StatelessWidget {
  const _FinishBinFields({required this.bin, this.color = Colors.white});

  final FinishDummyBin bin;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final fields = bin.fields;
    final wet = fields[CollectionCategories.wet] ?? 0;
    final dry = CollectionCategories.dry.fold<double>(
      0,
      (sum, name) => sum + (fields[name] ?? 0),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bin.placeName,
            style: styles.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final name in CollectionCategories.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: styles.bodyMedium?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${(fields[name] ?? 0).toStringAsFixed(1)} kg',
                    style: styles.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 6),
          _TotalLine(label: 'Wet Waste', kg: wet),
          const SizedBox(height: 2),
          _TotalLine(label: 'Dry Waste', kg: dry),
        ],
      ),
    );
  }
}

class _TotalLine extends StatelessWidget {
  const _TotalLine({required this.label, required this.kg});

  final String label;
  final double kg;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: styles.bodySmall?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          '${kg.toStringAsFixed(1)} kg',
          style: styles.bodyMedium?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
