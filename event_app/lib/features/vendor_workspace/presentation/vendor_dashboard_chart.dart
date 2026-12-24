import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/vendor_theme.dart';
import '../vendor_workspace.dart';
import 'vendor_widgets.dart';

class VendorChart extends StatelessWidget {
  const VendorChart({
    super.key,
    required this.series,
    required this.keyName,
    this.money = false,
  });
  final List<Map<String, dynamic>> series;
  final String keyName;
  final bool money;
  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) {
      return vendorEmpty('No activity in this reporting period.');
    }
    final maximum = series.fold<double>(
      0,
      (m, r) => math.max(m, num.tryParse('${r[keyName]}')?.toDouble() ?? 0),
    );
    return SizedBox(
      height: 180 + 60 * MediaQuery.textScalerOf(context).scale(1),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: series.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final r = series[i],
              value = num.tryParse('${r[keyName]}')?.toDouble(),
              label = vendorText(r['key']);
          return Semantics(
            label: '$label: ${money ? vendorMoney(r[keyName]) : r[keyName]}',
            child: SizedBox(
              width: 80,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    money ? vendorMoney(r[keyName]) : vendorText(r[keyName]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 30,
                    height: maximum > 0 && value != null
                        ? 120 * value / maximum
                        : 1,
                    decoration: BoxDecoration(
                      color: money
                          ? VendorColors.chart
                          : VendorColors.chartSecondary,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    label,
                    maxLines: 2,
                    style: const TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
