import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../widgets/glass_card.dart';
import '../widgets/platform_image.dart';
import '../services/user_data_service.dart';
import 'insight_screen.dart';
import 'memory_recall_screen.dart';
import 'new_entry_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fabController;
  late Animation<double> _fabAnim;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _fabAnim =
        CurvedAnimation(parent: _fabController, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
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
            builder: (context, statsSnapshot) {
              final stats = statsSnapshot.data ?? const UserStats();

              return Stack(
                children: [
                  CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: _buildHeader(stats)),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _buildSearchBar(),
                            const SizedBox(height: 20),
                            _buildTodaySummary(stats),
                            const SizedBox(height: 16),
                            _buildAIInsight(stats),
                            const SizedBox(height: 24),
                            _buildRecentEntriesHeader(),
                            const SizedBox(height: 12),
                            _buildLiveEntriesSection(),
                          ]),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    bottom: 24,
                    right: 20,
                    child: ScaleTransition(
                      scale: _fabAnim,
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const NewEntryScreen()),
                        ),
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            gradient: pal.primaryGradient,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: pal.primary.withValues(alpha: 0.4),
                                blurRadius: 20,
                                spreadRadius: 2,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(Icons.add_rounded,
                              color: pal.onPrimary, size: 30),
                        ),
                      ),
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

  Widget _buildHeader(UserStats stats) {
    final pal = context.palette;
    final rawName = stats.firstName.trim();
    final displayName = rawName.isNotEmpty ? rawName : 'Friend';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(gradient: pal.headerGradient),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: TextStyle(color: pal.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '$displayName! 👋',
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 26,
                      fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'How are you feeling today?',
                  style: TextStyle(color: pal.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          stats.profilePhotoPath != null
              ? Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    image: DecorationImage(
                      image: platformImageProvider(stats.profilePhotoPath!),
                      fit: BoxFit.cover,
                    ),
                    border: Border.all(
                        color: pal.primary.withValues(alpha: 0.5), width: 2),
                  ),
                )
              : Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: pal.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: pal.primary.withValues(alpha: 0.3),
                        blurRadius: 10,
                        spreadRadius: 1,
                      )
                    ],
                  ),
                  child: Center(
                    child: Text(
                      displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : 'U',
                      style: TextStyle(
                        color: pal.onPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final pal = context.palette;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MemoryRecallScreen()),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: pal.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Search your memories...',
              style: TextStyle(color: pal.textSecondary, fontSize: 15),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: pal.primaryGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Ask AI',
              style: TextStyle(
                  color: pal.onPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaySummary(UserStats stats) {
    final pal = context.palette;
    final emotion = stats.dominantEmotion;
    final stability = stats.stability;
    final color = AppColors.getEmotionColor(emotion);

    String summaryText;
    if (stats.entriesCount == 0) {
      summaryText =
          "Welcome to your Emotional Buddy! Start by recording how you feel today.";
    } else {
      summaryText =
          "You're showing steady emotional progress. Keep checking in daily to nurture your well-being.";
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Summary",
                style: TextStyle(
                    color: pal.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: pal.mutedFill,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Today',
                  style: TextStyle(color: pal.textSecondary, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: color.withValues(alpha: 0.4), width: 1.5),
                ),
                child: Center(
                  child: Text(AppColors.getEmotionEmoji(emotion),
                      style: const TextStyle(fontSize: 36)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${emotion[0].toUpperCase()}${emotion.substring(1)}',
                          style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 18),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$stability% stable',
                            style: TextStyle(color: color, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      summaryText,
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAIInsight(UserStats stats) {
    final pal = context.palette;
    String message;
    if (stats.entriesCount == 0) {
      message =
          "Every entry helps our AI understand your emotional patterns and provide tailored advice.";
    } else {
      message =
          "Your emotional resilience is growing. Regular self-reflection strengthens mental clarity and peace.";
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: pal.aiGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: pal.primary.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: pal.onPrimary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                Icon(Icons.psychology_rounded, color: pal.onPrimary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Insight',
                  style: TextStyle(
                      color: pal.onPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    color: pal.onPrimary.withValues(alpha: 0.9),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentEntriesHeader() {
    final pal = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Recent Entries',
          style: TextStyle(
              color: pal.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16),
        ),
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MemoryRecallScreen()),
          ),
          child: Text('See All',
              style: TextStyle(color: pal.primary, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _buildLiveEntriesSection() {
    final pal = context.palette;
    return StreamBuilder<List<DiaryEntry>>(
      stream: UserDataService.instance.streamUserEntries(limit: 5),
      builder: (context, snapshot) {
        final entries = snapshot.data ?? [];

        if (entries.isEmpty) {
          return GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              children: [
                Icon(Icons.edit_note_rounded,
                    color: pal.textSecondary, size: 46),
                const SizedBox(height: 12),
                Text(
                  'No Diary Entries Yet',
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  'Start expressing your feelings with text, voice, or facial analysis!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: pal.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NewEntryScreen()),
                  ),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: pal.primaryGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Record First Entry',
                      style: TextStyle(
                          color: pal.onPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: entries.map((entry) {
            final color = AppColors.getEmotionColor(entry.emotion);
            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      InsightScreen(entryId: entry.id, entry: entry),
                ),
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(15),
                          border:
                              Border.all(color: color.withValues(alpha: 0.4)),
                        ),
                        child: Center(
                          child: Text(
                            AppColors.getEmotionEmoji(entry.emotion),
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${entry.emotion[0].toUpperCase()}${entry.emotion.substring(1)}',
                                  style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14),
                                ),
                                Text(
                                  '${entry.date} · ${entry.time}',
                                  style: TextStyle(
                                      color: pal.textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              entry.text,
                              style: TextStyle(
                                  color: pal.textSecondary,
                                  fontSize: 13,
                                  height: 1.4),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right_rounded,
                          color: pal.textSecondary),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
