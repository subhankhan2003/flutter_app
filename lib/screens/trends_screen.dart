import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../widgets/glass_card.dart';
import '../services/user_data_service.dart';

class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key});

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> {
  int _touchedPieIndex = -1;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: pal.backgroundGradient),
        child: SafeArea(
          child: StreamBuilder<UserStats>(
            stream: UserDataService.instance.streamUserStats(),
            builder: (context, snapshot) {
              final stats = snapshot.data ?? const UserStats();

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader()),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildStatsGrid(stats),
                        const SizedBox(height: 20),
                        _buildMoodChart(),
                        const SizedBox(height: 20),
                        _buildEmotionDistribution(),
                        const SizedBox(height: 20),
                        _buildGrowthIndicator(),
                      ]),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(gradient: pal.headerGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Emotional Trends',
              style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Your emotional journey overview',
              style: TextStyle(color: pal.textSecondary, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(UserStats userStats) {
    final pal = context.palette;
    final stats = [
      {
        'label': 'Avg Mood',
        'value': userStats.avgMood.toStringAsFixed(1),
        'sub': 'healthy range',
        'color': pal.primary,
        'icon': Icons.favorite_rounded,
      },
      {
        'label': 'Streak',
        'value': '${userStats.streak}',
        'sub': 'days in a row',
        'color': pal.accent,
        'icon': Icons.local_fire_department_rounded,
      },
      {
        'label': 'Entries',
        'value': '${userStats.entriesCount}',
        'sub': 'total recorded',
        'color': pal.primary,
        'icon': Icons.book_rounded,
      },
      {
        'label': 'Stability',
        'value': '${userStats.stability}%',
        'sub': 'emotional balance',
        'color': pal.secondary,
        'icon': Icons.balance_rounded,
      },
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: stats.map((s) {
        final color = s['color'] as Color;
        return GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s['label'] as String,
                    style: TextStyle(color: pal.textSecondary, fontSize: 12),
                  ),
                  Icon(s['icon'] as IconData, color: color, size: 18),
                ],
              ),
              const Spacer(),
              Text(
                s['value'] as String,
                style: TextStyle(
                    color: color, fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                s['sub'] as String,
                style: TextStyle(color: pal.textSecondary, fontSize: 11),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMoodChart() {
    final pal = context.palette;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Weekly Mood Graph',
                style: TextStyle(
                    color: pal.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('This Week',
                    style: TextStyle(color: pal.primary, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: pal.border,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= mockMoodTrends.length) {
                          return const SizedBox();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            mockMoodTrends[idx].day,
                            style: TextStyle(
                                color: pal.textSecondary, fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: (mockMoodTrends.length - 1).toDouble(),
                minY: 0,
                maxY: 100,
                lineBarsData: [
                  LineChartBarData(
                    spots: mockMoodTrends.asMap().entries.map((e) {
                      return FlSpot(e.key.toDouble(), e.value.score);
                    }).toList(),
                    isCurved: true,
                    curveSmoothness: 0.35,
                    gradient: pal.primaryGradient,
                    barWidth: 3,
                    dotData: FlDotData(
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: pal.primary,
                          strokeWidth: 2,
                          strokeColor: pal.surface,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          pal.primary.withValues(alpha: 0.22),
                          Colors.transparent,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmotionDistribution() {
    final pal = context.palette;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Emotion Distribution',
            style: TextStyle(
                color: pal.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 15),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 160,
                height: 160,
                child: PieChart(
                  PieChartData(
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              response == null ||
                              response.touchedSection == null) {
                            _touchedPieIndex = -1;
                            return;
                          }
                          _touchedPieIndex =
                              response.touchedSection!.touchedSectionIndex;
                        });
                      },
                    ),
                    sections: mockEmotionDistribution.asMap().entries.map((e) {
                      final isTouched = e.key == _touchedPieIndex;
                      final color =
                          AppColors.getEmotionColor(e.value.emotion);
                      return PieChartSectionData(
                        value: e.value.percentage,
                        color: color,
                        radius: isTouched ? 68 : 56,
                        title: '${e.value.percentage.toInt()}%',
                        titleStyle: TextStyle(
                          color: pal.onPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                        titlePositionPercentageOffset: 0.6,
                      );
                    }).toList(),
                    sectionsSpace: 3,
                    centerSpaceRadius: 38,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: mockEmotionDistribution.asMap().entries.map((e) {
                    final color = AppColors.getEmotionColor(e.value.emotion);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              e.value.emotion,
                              style: TextStyle(
                                  color: pal.textPrimary, fontSize: 13),
                            ),
                          ),
                          Text(
                            '${e.value.percentage.toInt()}%',
                            style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthIndicator() {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: pal.supportiveGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: pal.secondary.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.trending_up_rounded, color: pal.onPrimary, size: 26),
              const SizedBox(width: 10),
              Text(
                'Emotional Growth',
                style: TextStyle(
                    color: pal.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16),
              ),
              const Spacer(),
              Text(
                '92%',
                style: TextStyle(
                    color: pal.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 22),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: 0.92,
              backgroundColor: pal.onPrimary.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation(pal.onPrimary),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            "You're showing exceptional emotional awareness and resilience. Keep up the incredible work!",
            style: TextStyle(
                color: pal.onPrimary.withValues(alpha: 0.92),
                fontSize: 14,
                height: 1.5),
          ),
        ],
      ),
    );
  }
}
