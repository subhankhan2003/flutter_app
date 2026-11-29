import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../widgets/glass_card.dart';
import '../services/user_data_service.dart';
import '../services/mongodb_service.dart';
import 'insight_screen.dart';

class MemoryRecallScreen extends StatefulWidget {
  const MemoryRecallScreen({super.key});

  @override
  State<MemoryRecallScreen> createState() => _MemoryRecallScreenState();
}

class _MemoryRecallScreenState extends State<MemoryRecallScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  bool _hasResults = false;
  bool _isSemanticSearch = false;
  List<DiaryEntry> _results = [];

  final List<String> _suggestedQueries = [
    'When did I feel most confident?',
    'What caused my stress this week?',
    'Show me peaceful moments with family',
    'How do I usually handle anxiety?',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _performSearch(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return;
    setState(() {
      _isSearching = true;
      _hasResults = false;
      _isSemanticSearch = false;
    });

    try {
      // 1. Perform semantic retrieval via MongoDB Atlas Vector Search
      final searchResults =
          await MongoDBService().semanticSearch(cleanQuery, topK: 10);

      final userEntries =
          await UserDataService.instance.streamUserEntries(limit: 100).first;
      final entryMap = {for (var e in userEntries) e.id: e};

      final List<DiaryEntry> matchedEntries = [];
      for (final item in searchResults) {
        final eid = item['entry_id'] as String?;
        if (eid != null && entryMap.containsKey(eid)) {
          matchedEntries.add(entryMap[eid]!);
        } else if (eid != null) {
          final dateStr = item['entry_date'] as String? ?? 'Recent';
          final emotionStr =
              (item['overall_emotion'] as String? ?? 'neutral').toLowerCase();
          final textStr = item['text'] as String? ?? '';
          matchedEntries.add(DiaryEntry(
            id: eid,
            date: dateStr,
            time: 'Memory',
            emotion: emotionStr,
            confidence:
                ((item['score'] as num? ?? 0.8) * 100).round().clamp(50, 100),
            text: textStr,
            aiInsight: 'Retrieved via AI semantic memory search.',
            tags: (item['tags'] as List<dynamic>?)
                    ?.map((t) => t.toString())
                    .toList() ??
                ['memory', emotionStr],
            type: item['entry_type'] as String? ?? 'text',
          ));
        }
      }

      if (mounted) {
        setState(() {
          _isSearching = false;
          _hasResults = true;
          _isSemanticSearch = matchedEntries.isNotEmpty;
          _results = matchedEntries.isNotEmpty
              ? matchedEntries
              : userEntries.where((e) {
                  final qLower = cleanQuery.toLowerCase();
                  return e.text.toLowerCase().contains(qLower) ||
                      e.emotion.toLowerCase().contains(qLower) ||
                      e.tags.any((t) => t.toLowerCase().contains(qLower));
                }).toList();
        });
      }
    } catch (_) {
      // Graceful fallback to local substring search
      try {
        final userEntries =
            await UserDataService.instance.streamUserEntries(limit: 50).first;
        final qLower = cleanQuery.toLowerCase();
        final matches = userEntries.where((e) {
          return e.text.toLowerCase().contains(qLower) ||
              e.emotion.toLowerCase().contains(qLower) ||
              e.tags.any((t) => t.toLowerCase().contains(qLower));
        }).toList();

        if (mounted) {
          setState(() {
            _isSearching = false;
            _hasResults = true;
            _isSemanticSearch = false;
            _results = matches;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _isSearching = false;
            _hasResults = true;
            _isSemanticSearch = false;
            _results = [];
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: pal.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              _buildSearchBar(),
              Expanded(
                child: _isSearching
                    ? _buildLoading()
                    : _hasResults
                        ? _buildResults()
                        : _buildSuggestions(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(gradient: pal.headerGradient),
      child: Row(
        children: [
          if (Navigator.canPop(context))
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: pal.mutedFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.arrow_back_ios_new_rounded,
                    color: pal.textPrimary, size: 18),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Memory Recall',
                    style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                Text('Search your emotional history',
                    style: TextStyle(color: pal.textSecondary, fontSize: 13)),
              ],
            ),
          ),
          Icon(Icons.manage_search_rounded, color: pal.primary, size: 30),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final pal = context.palette;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: pal.textPrimary),
              onSubmitted: _performSearch,
              decoration: InputDecoration(
                hintText: 'Ask about your memories...',
                hintStyle: TextStyle(color: pal.textSecondary),
                prefixIcon:
                    Icon(Icons.search_rounded, color: pal.textSecondary),
                filled: true,
                fillColor: pal.mutedFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: pal.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: pal.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: pal.primary, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _performSearch(_searchController.text),
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: pal.primaryGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.send_rounded, color: pal.onPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    final pal = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suggested Queries',
            style: TextStyle(
                color: pal.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5),
          ),
          const SizedBox(height: 12),
          ..._suggestedQueries.map((q) {
            return GestureDetector(
              onTap: () {
                _searchController.text = q;
                _performSearch(q);
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                  boxShadow: [
                    BoxShadow(
                      color: pal.cardShadow,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.chat_bubble_outline_rounded,
                        color: pal.primary, size: 18),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(q,
                          style:
                              TextStyle(color: pal.textPrimary, fontSize: 14)),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded,
                        color: pal.textSecondary, size: 14),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: pal.aiGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.psychology_rounded, color: pal.onPrimary, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AI Memory Tips',
                          style: TextStyle(
                              color: pal.onPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                      const SizedBox(height: 5),
                      Text(
                        'Ask natural questions about your emotions. The AI understands context, time references, and patterns.',
                        style: TextStyle(
                            color: pal.onPrimary.withValues(alpha: 0.9),
                            fontSize: 13,
                            height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    final pal = context.palette;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: pal.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: pal.primary.withValues(alpha: 0.35),
                    blurRadius: 30,
                    spreadRadius: 5)
              ],
            ),
            child:
                Icon(Icons.psychology_rounded, color: pal.onPrimary, size: 48),
          ),
          const SizedBox(height: 28),
          Text('Searching your memories...',
              style: TextStyle(color: pal.textPrimary, fontSize: 16)),
          const SizedBox(height: 8),
          Text('Analyzing patterns with AI',
              style: TextStyle(color: pal.textSecondary, fontSize: 14)),
          const SizedBox(height: 24),
          SizedBox(
              width: 40, child: LinearProgressIndicator(color: pal.primary)),
        ],
      ),
    );
  }

  Widget _buildResults() {
    final pal = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCard(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: pal.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.psychology_rounded,
                      color: pal.primary, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Found ${_results.length} matching memories',
                            style: TextStyle(
                                color: pal.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14),
                          ),
                          if (_isSemanticSearch) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: pal.primary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: pal.primary.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                'AI Semantic Match',
                                style: TextStyle(
                                  color: pal.primary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '"${_searchController.text}"',
                        style:
                            TextStyle(color: pal.textSecondary, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'TIMELINE',
            style: TextStyle(
                color: pal.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5),
          ),
          const SizedBox(height: 14),
          ..._results.asMap().entries.map((mapEntry) {
            final entry = mapEntry.value;
            final color = AppColors.getEmotionColor(entry.emotion);
            final isLast = mapEntry.key == _results.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Column(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: color.withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  spreadRadius: 2)
                            ],
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: pal.border,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                InsightScreen(entryId: entry.id, entry: entry),
                          ),
                        ),
                        child: GlassCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                          AppColors.getEmotionEmoji(
                                              entry.emotion),
                                          style: const TextStyle(fontSize: 20)),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${entry.emotion[0].toUpperCase()}${entry.emotion.substring(1)}',
                                        style: TextStyle(
                                            color: color,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('${entry.confidence}%',
                                        style: TextStyle(
                                            color: color, fontSize: 11)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                entry.text,
                                style: TextStyle(
                                    color: pal.textSecondary,
                                    fontSize: 13,
                                    height: 1.45),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(entry.time,
                                  style: TextStyle(
                                      color: pal.textSecondary, fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
