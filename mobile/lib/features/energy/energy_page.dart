import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/building_cubit.dart';
import '../../theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Energy Analytics screen (design page 6): total consumption,
/// live demand, peak, hourly/weekly/monthly charts, breakdown.
class EnergyPage extends StatefulWidget {
  const EnergyPage({super.key, required this.onBell});
  final VoidCallback onBell;

  @override
  State<EnergyPage> createState() => _EnergyPageState();
}

class _EnergyPageState extends State<EnergyPage> {
  String _range = 'Today';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    final e = state.energy;
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final now = DateTime.now();

    return Column(
      children: [
        CampusHeader(
          title: 'Energy Analytics',
          subtitle: 'Understand demand. Use energy wisely.',
          onBell: widget.onBell,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<BuildingCubit>().refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.calendar_month_outlined,
                        color: AppColors.muted),
                    title: Text('${months[now.month - 1]} ${now.year}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.muted),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('TOTAL CONSUMPTION',
                                style: TextStyle(
                                    color: Color(0xFFB9CBD8),
                                    fontSize: 12,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w600)),
                          ),
                          Icon(Icons.bolt_rounded,
                              color: Colors.greenAccent.shade100),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text('${e.monthKwh.toStringAsFixed(1)} kWh',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(
                        '${e.vsLastMonthPct.abs().toStringAsFixed(1)}% less than last month',
                        style: const TextStyle(
                            color: Color(0xFF7FD6B4), fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Live demand',
                        value: '${e.liveDemandKw.toStringAsFixed(1)} kW',
                        caption: 'Right now',
                        icon: Icons.bolt_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'Peak demand',
                        value: '${e.peakKw.toStringAsFixed(1)} kW',
                        caption: 'Today at ${e.peakAt}',
                        icon: Icons.trending_up_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Today',
                        value: '${e.todayKwh.toStringAsFixed(1)} kWh',
                        caption:
                            '${e.vsYesterdayPct.abs().toStringAsFixed(1)}% vs yesterday',
                        icon: Icons.today_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'This week',
                        value: '${e.weeklyTotal.toStringAsFixed(1)} kWh',
                        caption: 'Last 7 days',
                        icon: Icons.date_range_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle('Consumption'),
                        const SizedBox(height: 12),
                        FilterChips(
                          options: const ['Today', 'Week', 'Month'],
                          selected: _range,
                          onSelected: (v) => setState(() => _range = v),
                        ),
                        const SizedBox(height: 16),
                        if (_range == 'Today')
                          AreaLineChart(values: e.hourlyKw, height: 180)
                        else if (_range == 'Week')
                          BarChart(points: e.weekly, height: 190)
                        else
                          BarChart(points: e.monthly, height: 190),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle('Where energy goes'),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            DonutChart(breakdown: e.breakdown),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                children: [
                                  for (var i = 0; i < e.breakdown.length; i++)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 14),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 12,
                                            height: 12,
                                            decoration: BoxDecoration(
                                              color: DonutChart.colors[
                                                  i % DonutChart.colors.length],
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(e.breakdown[i].label,
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: 13.5)),
                                                Text(
                                                    '${e.breakdown[i].kwh.toStringAsFixed(1)} kWh',
                                                    style: const TextStyle(
                                                        color: AppColors.muted,
                                                        fontSize: 12)),
                                              ],
                                            ),
                                          ),
                                          Text('${e.breakdown[i].pct}%',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.ink)),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.eco_outlined,
                          color: AppColors.emeraldDark),
                    ),
                    title: const Text('Eco tip',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${state.availableRooms} rooms are empty now. Turning their AC off saves about '
                        '${(state.availableRooms * 0.9).toStringAsFixed(0)} kW.'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
