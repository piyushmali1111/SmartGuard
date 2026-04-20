import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/rssi_provider.dart';
import '../../models/rssi_point.dart';

class RssiGraphScreen extends ConsumerStatefulWidget {
  const RssiGraphScreen({super.key});

  @override
  ConsumerState<RssiGraphScreen> createState() => _RssiGraphScreenState();
}

class _RssiGraphScreenState extends ConsumerState<RssiGraphScreen>
    with SingleTickerProviderStateMixin {
  String _selectedFilter = 'All';
  late AnimationController _liveController;
  late Animation<double> _liveAnimation;

  final List<String> _filters = ['All', 'Node 1', 'Node 2', 'Node 3'];

  @override
  void initState() {
    super.initState();
    _liveController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _liveAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _liveController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _liveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rssiData = ref.watch(rssiProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'RF Signal Monitor',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Node selector chips
            _buildFilterChips(),

            const SizedBox(height: 16),

            // Current values row
            _buildCurrentValues(rssiData),

            const SizedBox(height: 16),

            // Main chart card
            Expanded(child: _buildChartCard(rssiData)),

            const SizedBox(height: 16),

            // Variance analysis
            _buildVariancePanel(rssiData),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() => _selectedFilter = filter);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.accentCyan.withOpacity(0.08)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.accentCyan
                        : AppColors.cardBorder,
                  ),
                ),
                child: Text(
                  filter,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isSelected
                        ? AppColors.accentCyan
                        : AppColors.textFaint,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCurrentValues(RssiData rssiData) {
    return Row(
      children: [
        Expanded(
          child: _currentValueCard(
            'NODE 1',
            rssiData.latestNode1 != null
                ? '${rssiData.latestNode1!.value.toStringAsFixed(0)} dBm'
                : '-- dBm',
            AppColors.accentCyan,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _currentValueCard(
            'NODE 2',
            rssiData.latestNode2 != null
                ? '${rssiData.latestNode2!.value.toStringAsFixed(0)} dBm'
                : '-- dBm',
            AppColors.accentViolet,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _currentValueCard(
            'NODE 3',
            rssiData.latestNode3 != null
                ? '${rssiData.latestNode3!.value.toStringAsFixed(0)} dBm'
                : '-- dBm',
            AppColors.accentAmber,
          ),
        ),
      ],
    );
  }

  Widget _currentValueCard(String label, String value, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 2,
            height: 32,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 10,
                  color: AppColors.textDim,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(RssiData rssiData) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'RSSI over Time',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              AnimatedBuilder(
                animation: _liveAnimation,
                builder: (context, _) {
                  return Opacity(
                    opacity: _liveAnimation.value,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.accentCyan.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.accentCyan.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AppColors.accentCyan,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'LIVE',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accentCyan,
                              letterSpacing: 2.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Flat = no movement  •  Fluctuating = human detected',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _buildChart(rssiData),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(RssiData rssiData) {
    final showNode1 =
        _selectedFilter == 'All' || _selectedFilter == 'Node 1';
    final showNode2 =
        _selectedFilter == 'All' || _selectedFilter == 'Node 2';
    final showNode3 =
        _selectedFilter == 'All' || _selectedFilter == 'Node 3';

    List<LineChartBarData> lineBars = [];

    if (showNode1 && rssiData.node1.isNotEmpty) {
      lineBars.add(
        LineChartBarData(
          spots: _toSpots(rssiData.node1),
          isCurved: true,
          curveSmoothness: 0.3,
          color: AppColors.accentCyan,
          barWidth: 2,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: AppColors.accentCyan.withOpacity(0.06),
          ),
        ),
      );
    }

    if (showNode2 && rssiData.node2.isNotEmpty) {
      lineBars.add(
        LineChartBarData(
          spots: _toSpots(rssiData.node2),
          isCurved: true,
          curveSmoothness: 0.3,
          color: AppColors.accentViolet,
          barWidth: 1.5,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: false),
        ),
      );
    }

    if (showNode3 && rssiData.node3.isNotEmpty) {
      lineBars.add(
        LineChartBarData(
          spots: _toSpots(rssiData.node3),
          isCurved: true,
          curveSmoothness: 0.3,
          color: AppColors.accentAmber,
          barWidth: 1.5,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: false),
        ),
      );
    }

    if (lineBars.isEmpty) {
      return Center(
        child: Text(
          'Waiting for RSSI data...',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 13,
            color: AppColors.textMuted,
          ),
        ),
      );
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 20,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: AppColors.navBorder,
              strokeWidth: 0.5,
            );
          },
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          bottomTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 20,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 10,
                    color: AppColors.textGrid,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minY: -100,
        maxY: -40,
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBgColor: AppColors.navBorder,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                Color color;
                if (spot.barIndex == 0 && showNode1) {
                  color = AppColors.accentCyan;
                } else if ((spot.barIndex == 1 && showNode2) ||
                    (spot.barIndex == 0 && !showNode1 && showNode2)) {
                  color = AppColors.accentViolet;
                } else {
                  color = AppColors.accentAmber;
                }
                return LineTooltipItem(
                  '${spot.y.toStringAsFixed(0)} dBm',
                  GoogleFonts.spaceGrotesk(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: lineBars,
      ),
      duration: const Duration(milliseconds: 250),
    );
  }

  List<FlSpot> _toSpots(List<RssiPoint> points) {
    return List.generate(points.length, (i) {
      return FlSpot(i.toDouble(), points[i].value);
    });
  }

  Widget _buildVariancePanel(RssiData rssiData) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Variance Analysis',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _varianceCard(
                  'Node 1', rssiData.node1Variance, AppColors.accentCyan),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _varianceCard(
                  'Node 2', rssiData.node2Variance, AppColors.accentViolet),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _varianceCard(
                  'Node 3', rssiData.node3Variance, AppColors.accentAmber),
            ),
          ],
        ),
      ],
    );
  }

  Widget _varianceCard(String label, double variance, Color accentColor) {
    final isActive = variance > 5.0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.danger.withOpacity(0.03)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isActive
              ? AppColors.danger.withOpacity(0.3)
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 11,
              color: AppColors.textDim,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            variance.toStringAsFixed(1),
            style: GoogleFonts.spaceGrotesk(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isActive ? AppColors.danger : AppColors.textSecondary,
            ),
          ),
          if (isActive) ...[
            const SizedBox(height: 4),
            Text(
              '⚠ Active',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 10,
                color: AppColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
