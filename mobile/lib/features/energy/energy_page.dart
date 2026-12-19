import 'package:flutter/material.dart';
import '../../l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/building_cubit.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Energy Analytics screen (design page 6): total consumption,
/// live demand, peak, hourly/weekly/monthly charts, breakdown.
class EnergyPage extends StatefulWidget {
  const EnergyPage({super.key});

  @override
  State<EnergyPage> createState() => _EnergyPageState();
}

class _EnergyPageState extends State<EnergyPage> {
  String _range = 'Today';
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  static const _months = [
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

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _selectedMonth.year == now.year && _selectedMonth.month == now.month;
  }

  /// Deterministic demo history: seasonal factor per calendar month,
  /// anchored so the current month matches the seed figures exactly.
  double _demoFactor(DateTime month) {
    const seasonal = [
      0.92,
      0.88,
      0.95,
      1.02,
      1.10,
      1.18,
      1.24,
      1.22,
      1.12,
      1.04,
      0.97,
      1.0
    ];
    final now = DateTime.now();
    final yearDrift = 1 + (month.year - now.year) * 0.03;
    return seasonal[month.month - 1] / seasonal[now.month - 1] * yearDrift;
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    var year = _selectedMonth.year;
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('Select month'),
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        color: AppColors.emeraldDark,
                        onPressed: year > now.year - 3
                            ? () => setSheetState(() => year--)
                            : null,
                      ),
                      Text('$year',
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy)),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        color: AppColors.emeraldDark,
                        onPressed: year < now.year
                            ? () => setSheetState(() => year++)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 2.4,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    children: [
                      for (var m = 1; m <= 12; m++)
                        Builder(builder: (_) {
                          final future = year == now.year && m > now.month;
                          final selected = year == _selectedMonth.year &&
                              m == _selectedMonth.month;
                          return OutlinedButton(
                            onPressed: future
                                ? null
                                : () => Navigator.pop(
                                    sheetContext, DateTime(year, m)),
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  selected ? AppColors.emerald : AppColors.mint,
                              foregroundColor: selected
                                  ? Colors.white
                                  : AppColors.emeraldDark,
                              side: BorderSide.none,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(
                                context.t(_months[m - 1].substring(0, 3)),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                          );
                        }),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selectedMonth = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BuildingCubit>().state;
    final e = state.energy;
    final isDemo = state.connectionLabel.startsWith('Demo');
    // Demo: scale figures deterministically for the selected month.
    // Live/API: keep real figures; past months get an honest note.
    final factor = isDemo ? _demoFactor(_selectedMonth) : 1.0;
    final monthTotal = e.monthKwh * factor;
    final prevMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    final vsPrevPct =
        isDemo ? (factor / _demoFactor(prevMonth) - 1) * 100 : e.vsLastMonthPct;
    final daysInMonth =
        DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    final monthLabel =
        '${context.t(_months[_selectedMonth.month - 1])} ${_selectedMonth.year}';
    final monthlyPoints = isDemo
        ? [
            for (var i = 0; i < e.monthly.length; i++)
              EnergyPoint(
                  '${i * 7 + 1}–${(i + 1) * 7 > daysInMonth ? daysInMonth : (i + 1) * 7} ${_months[_selectedMonth.month - 1].substring(0, 3)}',
                  e.monthly[i].kwh * factor),
          ]
        : e.monthly;
    final breakdown = isDemo
        ? [
            for (final b in e.breakdown)
              EnergyBreakdown(b.label, b.kwh * factor, b.pct)
          ]
        : e.breakdown;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<BuildingCubit>().refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Card(
                  child: ListTile(
                    key: const ValueKey('energy-month-selector'),
                    onTap: _pickMonth,
                    leading: const Icon(Icons.calendar_month_outlined,
                        color: AppColors.muted),
                    title: Text(monthLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.muted),
                  ),
                ),
                if (!isDemo && !_isCurrentMonth) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Historical data is not available in this mode yet — showing current figures.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                  ),
                ],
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
                          Expanded(
                            child: Text(context.t('TOTAL CONSUMPTION'),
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
                      Text('${monthTotal.toStringAsFixed(1)} kWh',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(
                        '${vsPrevPct.abs().toStringAsFixed(1)}% ${vsPrevPct <= 0 ? 'less' : 'more'} than previous month',
                        style:
                            TextStyle(color: Color(0xFF7FD6B4), fontSize: 13),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: context.t('Live demand'),
                        value: '${e.liveDemandKw.toStringAsFixed(1)} kW',
                        caption: context.t('Right now'),
                        icon: Icons.bolt_rounded,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: context.t('Peak demand'),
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
                        label: _isCurrentMonth || !isDemo
                            ? 'Today'
                            : 'Daily average',
                        value: _isCurrentMonth || !isDemo
                            ? '${e.todayKwh.toStringAsFixed(1)} kWh'
                            : '${(monthTotal / daysInMonth).toStringAsFixed(1)} kWh',
                        caption: _isCurrentMonth || !isDemo
                            ? '${e.vsYesterdayPct.abs().toStringAsFixed(1)}% vs yesterday'
                            : 'Per day in $monthLabel',
                        icon: Icons.today_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: _isCurrentMonth || !isDemo
                            ? 'This week'
                            : 'Weekly average',
                        value: _isCurrentMonth || !isDemo
                            ? '${e.weeklyTotal.toStringAsFixed(1)} kWh'
                            : '${(monthTotal / daysInMonth * 7).toStringAsFixed(1)} kWh',
                        caption: _isCurrentMonth || !isDemo
                            ? 'Last 7 days'
                            : 'Per week in $monthLabel',
                        icon: Icons.date_range_rounded,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle(context.t('Consumption')),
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
                          BarChart(points: monthlyPoints, height: 190),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle(context.t('Where energy goes')),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            DonutChart(breakdown: breakdown),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                children: [
                                  for (var i = 0; i < breakdown.length; i++)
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
                                                Text(
                                                    context
                                                        .t(breakdown[i].label),
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: 13.5)),
                                                Text(
                                                    '${breakdown[i].kwh.toStringAsFixed(1)} kWh',
                                                    style: const TextStyle(
                                                        color: AppColors.muted,
                                                        fontSize: 12)),
                                              ],
                                            ),
                                          ),
                                          Text('${breakdown[i].pct}%',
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
                      child: Icon(Icons.eco_outlined,
                          color: AppColors.emeraldDark),
                    ),
                    title: Text(context.t('Eco tip'),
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
