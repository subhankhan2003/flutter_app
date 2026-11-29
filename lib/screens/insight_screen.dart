import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../widgets/glass_card.dart';

class InsightScreen extends StatefulWidget {
  final String entryId;
  final DiaryEntry? entry;
  const InsightScreen({super.key, required this.entryId, this.entry});

  @override
  State<InsightScreen> createState() => _InsightScreenState();
}

class _InsightScreenState extends State<InsightScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;
  late Animation<double> _slideUp;

  DiaryEntry get _entry {
    if (widget.entry != null) {
      return widget.entry!;
    }
    try {
      return mockEntries.firstWhere((e) => e.id == widget.entryId);
    } catch (_) {
      return mockEntries.first;
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideUp = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final entry = _entry;
    final color = AppColors.getEmotionColor(entry.emotion);
    final tips = copingTips[entry.emotion];

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: pal.backgroundGradient),
        child: FadeTransition(
          opacity: _fadeIn,
          child: CustomScrollView(
            slivers: [
              _buildAppBar(entry, color),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    AnimatedBuilder(
                      animation: _slideUp,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(0, _slideUp.value),
                        child: child,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildEntryCard(entry, color),
                          const SizedBox(height: 16),
                          _buildAIAnalysisCard(entry),
                          const SizedBox(height: 16),
                          _buildMetricsCard(),
                          if (tips != null) ...[
                            const SizedBox(height: 16),
                            _buildCopingTipsCard(tips),
                          ],
                          const SizedBox(height: 24),
                          GradientButton(
                            text: 'Back to Home',
                            onTap: () => Navigator.pop(context),
                            icon: Icon(Icons.arrow_back_rounded,
                                color: pal.onPrimary, size: 20),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(DiaryEntry entry, Color color) {
    final pal = context.palette;
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: color.withValues(alpha: 0.85),
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: pal.surface.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.arrow_back_ios_new_rounded,
              color: pal.textPrimary, size: 18),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withValues(alpha: 0.85), pal.surface],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Text(AppColors.getEmotionEmoji(entry.emotion),
                  style: const TextStyle(fontSize: 72)),
              const SizedBox(height: 8),
              Text(
                '${entry.emotion[0].toUpperCase()}${entry.emotion.substring(1)}',
                style: TextStyle(
                    color: color, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${entry.confidence}% confidence',
                  style: TextStyle(color: color, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEntryCard(DiaryEntry entry, Color color) {
    final pal = context.palette;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today_rounded,
                  color: pal.textSecondary, size: 15),
              const SizedBox(width: 6),
              Text(entry.date,
                  style: TextStyle(color: pal.textSecondary, fontSize: 13)),
              const SizedBox(width: 16),
              Icon(Icons.access_time_rounded,
                  color: pal.textSecondary, size: 15),
              const SizedBox(width: 6),
              Text(entry.time,
                  style: TextStyle(color: pal.textSecondary, fontSize: 13)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pal.mutedFill,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(entry.type,
                    style: TextStyle(color: pal.textSecondary, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            entry.text,
            style:
                TextStyle(color: pal.textPrimary, fontSize: 15, height: 1.65),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: entry.tags.map((tag) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child:
                    Text('#$tag', style: TextStyle(color: color, fontSize: 12)),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAIAnalysisCard(DiaryEntry entry) {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: pal.aiGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: pal.primary.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: pal.onPrimary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.psychology_rounded,
                    color: pal.onPrimary, size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                'AI Analysis',
                style: TextStyle(
                    color: pal.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            entry.aiInsight,
            style: TextStyle(
                color: pal.onPrimary.withValues(alpha: 0.92),
                fontSize: 14,
                height: 1.65),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsCard() {
    final pal = context.palette;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Emotional Metrics',
            style: TextStyle(
                color: pal.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 15),
          ),
          const SizedBox(height: 18),
          _metricRow('Overall Stability', 85, pal.primary),
          const SizedBox(height: 14),
          _metricRow('Consistency', 78, AppColors.moodSad),
          const SizedBox(height: 14),
          _metricRow('Growth', 92, pal.secondary),
        ],
      ),
    );
  }

  Widget _metricRow(String label, int value, Color color) {
    final pal = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(color: pal.textSecondary, fontSize: 13)),
            Text('$value%',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value / 100,
            backgroundColor: pal.mutedFill,
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 7,
          ),
        ),
      ],
    );
  }

  Widget _buildCopingTipsCard(List<String> tips) {
    final pal = context.palette;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.moodHappy.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.lightbulb_rounded,
                    color: AppColors.moodHappy, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'Coping Tips',
                style: TextStyle(
                    color: pal.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...tips.asMap().entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.moodHappy.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Center(
                      child: Text(
                        '${entry.key + 1}',
                        style: const TextStyle(
                          color: AppColors.moodHappy,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: TextStyle(
                          color: pal.textSecondary, fontSize: 14, height: 1.5),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
