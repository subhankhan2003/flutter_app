import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../services/user_data_service.dart';
import '../services/mongodb_service.dart';

class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key});

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> {
  int _touchedPieIndex = -1;
  int _selectedDays = 7;
  bool _isLoading = true;
  String? _errorMessage;

  // Analytics data from backend
  List<Map<String, dynamic>> _emotionDistribution = [];
  List<Map<String, dynamic>> _dailyMoodTrend = [];
  Map<String, dynamic> _summary = {};
  double _growthScore = 0;
  String _insight = '';

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await MongoDBService().getAnalytics(days: _selectedDays);
      if (result != null && mounted) {
        setState(() {
          _emotionDistribution =
              (result['emotionDistribution'] as List<dynamic>? ?? [])
                  .map((e) => e as Map<String, dynamic>)
                  .toList();
          _dailyMoodTrend = (result['dailyMoodTrend'] as List<dynamic>? ?? [])
              .map((e) => e as Map<String, dynamic>)
              .toList();
          _summary = result['summary'] as Map<String, dynamic>? ?? {};
          _growthScore = (result['growthScore'] as num?)?.toDouble() ?? 0;
          _insight = result['insight'] as String? ?? '';
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to load analytics. Check your connection.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Error: $e';
        });
      }
    }
  }

  void _changePeriod(int days) {
    if (days == _selectedDays) return;
    setState(() => _selectedDays = days);
    _fetchAnalytics();
  }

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
                        _buildPeriodSelector(),
                        const SizedBox(height: 16),
                        if (_isLoading)
                          _buildLoadingState()
                        else if (_errorMessage != null)
                          _buildErrorState()
                        else ...[
                          _buildMoodChart(),
                          const SizedBox(height: 20),
                          _buildEmotionDistribution(),
                          const SizedBox(height: 20),
                          _buildGrowthIndicator(),
                        ],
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
    final positiveCount = _summary['positiveCount'] as int? ?? 0;
    final negativeCount = _summary['negativeCount'] as int? ?? 0;
    final totalEntries = _summary['totalEntries'] as int? ?? userStats.entriesCount;
    final avgMood = (_summary['avgMood'] as num?)?.toDouble() ?? userStats.avgMood;

    final stats = [
      {
        'label': 'Avg Mood',
        'value': avgMood.toStringAsFixed(1),
        'sub': 'out of 100',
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
        'value': '$totalEntries',
        'sub': 'this period',
        'color': pal.primary,
        'icon': Icons.book_rounded,
      },
      {
        'label': 'Positive',
        'value': '$positiveCount',
        'sub': 'vs $negativeCount negative',
        'color': pal.secondary,
        'icon': Icons.thumb_up_rounded,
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

  Widget _buildPeriodSelector() {
    final pal = context.palette;
    final periods = [
      {'label': '7 Days', 'days': 7},
      {'label': '14 Days', 'days': 14},
      {'label': '30 Days', 'days': 30},
    ];
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: periods.map((p) {
          final isActive = _selectedDays == p['days'];
          return Expanded(
            child: GestureDetector(
              onTap: () => _changePeriod(p['days'] as int),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isActive
                      ? pal.primary.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  p['label'] as String,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isActive ? pal.primary : pal.textSecondary,
                    fontSize: 13,
                    fontWeight:
                        isActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLoadingState() {
    final pal = context.palette;
    return GlassCard(
      child: SizedBox(
        height: 200,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: pal.primary),
              const SizedBox(height: 16),
              Text(
                'Analyzing your emotions...',
                style: TextStyle(color: pal.textSecondary, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    final pal = context.palette;
    return GlassCard(
      child: SizedBox(
        height: 200,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off_rounded, color: pal.textSecondary, size: 40),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: pal.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _fetchAnalytics,
                icon: Icon(Icons.refresh_rounded, size: 18, color: pal.primary),
                label: Text('Retry',
                    style: TextStyle(color: pal.primary, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMoodChart() {
    final pal = context.palette;

    if (_dailyMoodTrend.isEmpty) {
      return GlassCard(
        child: SizedBox(
          height: 200,
          child: Center(
            child: Text('No mood data for this period yet.',
                style: TextStyle(color: pal.textSecondary, fontSize: 14)),
          ),
        ),
      );
    }

    final spots = _dailyMoodTrend.asMap().entries.map((e) {
      final score = (e.value['score'] as num).toDouble();
      return FlSpot(e.key.toDouble(), score);
    }).toList();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Mood Trend',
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
                child: Text('$_selectedDays Days',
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
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= _dailyMoodTrend.length) {
                          return const SizedBox();
                        }
                        // Show every label if <=7 entries, else every 2nd
                        if (_dailyMoodTrend.length > 7 && idx % 2 != 0) {
                          return const SizedBox();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _dailyMoodTrend[idx]['label'] as String? ??
                                '',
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
                maxX: (_dailyMoodTrend.length - 1).toDouble(),
                minY: 0,
                maxY: 100,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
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

    if (_emotionDistribution.isEmpty) {
      return GlassCard(
        child: SizedBox(
          height: 200,
          child: Center(
            child: Text('No emotion data yet.',
                style: TextStyle(color: pal.textSecondary, fontSize: 14)),
          ),
        ),
      );
    }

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
                    sections:
                        _emotionDistribution.asMap().entries.map((e) {
                      final isTouched = e.key == _touchedPieIndex;
                      final emotion =
                          e.value['emotion'] as String? ?? 'neutral';
                      final percentage =
                          (e.value['percentage'] as num).toDouble();
                      final color = AppColors.getEmotionColor(emotion);
                      return PieChartSectionData(
                        value: percentage,
                        color: color,
                        radius: isTouched ? 68 : 56,
                        title: '${percentage.toInt()}%',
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
                  children:
                      _emotionDistribution.asMap().entries.map((e) {
                    final emotion =
                        e.value['emotion'] as String? ?? 'neutral';
                    final percentage =
                        (e.value['percentage'] as num).toDouble();
                    final color = AppColors.getEmotionColor(emotion);
                    final display = emotion[0].toUpperCase() +
                        emotion.substring(1);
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
                              display,
                              style: TextStyle(
                                  color: pal.textPrimary, fontSize: 13),
                            ),
                          ),
                          Text(
                            '${percentage.toInt()}%',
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
    final growthNormalized = (_growthScore / 100).clamp(0.0, 1.0);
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
                '${_growthScore.toInt()}%',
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
              value: growthNormalized,
              backgroundColor: pal.onPrimary.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation(pal.onPrimary),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _insight.isNotEmpty
                ? _insight
                : "Keep journaling to build deeper emotional awareness.",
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
