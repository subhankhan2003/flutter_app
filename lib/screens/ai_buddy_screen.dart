import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/user_data_service.dart';
import '../services/mongodb_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/mock_data.dart';
import 'insight_screen.dart';

class _ChatMessage {
  final String text;
  final bool isUser;
  final String time;
  final List<_SourceRef>? sources;
  _ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.sources,
  });
}

class _SourceRef {
  final String entryId;
  final String entryDate;
  final String overallEmotion;
  _SourceRef({
    required this.entryId,
    required this.entryDate,
    this.overallEmotion = 'neutral',
  });
}

class AIBuddyScreen extends StatefulWidget {
  const AIBuddyScreen({super.key});

  @override
  State<AIBuddyScreen> createState() => _AIBuddyScreenState();
}

class _AIBuddyScreenState extends State<AIBuddyScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  bool _showSmartReplies = true;
  late final List<_ChatMessage> _messages;

  @override
  void initState() {
    super.initState();
    final initialName = _getInitialFirstName();
    _messages = [
      _ChatMessage(
        text:
            "Hi $initialName! I'm your Emotional Buddy 💜 How are you feeling today? I'm here to listen and support you.",
        isUser: false,
        time: _currentTime(),
      ),
    ];

    _loadUserFirstName();
  }

  Future<void> _loadUserFirstName() async {
    try {
      final stats = await UserDataService.instance.getUserStatsOnce();
      if (!mounted) return;
      final realFirstName =
          stats.firstName.isNotEmpty ? stats.firstName : 'Friend';
      if (_messages.isNotEmpty &&
          !_messages[0].isUser &&
          _messages[0].text.startsWith('Hi ')) {
        setState(() {
          _messages[0] = _ChatMessage(
            text:
                "Hi $realFirstName! I'm your Emotional Buddy 💜 How are you feeling today? I'm here to listen and support you.",
            isUser: false,
            time: _messages[0].time,
          );
        });
      }
    } catch (_) {}
  }

  String _getInitialFirstName() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final raw = (user.displayName != null && user.displayName!.isNotEmpty)
          ? user.displayName
          : user.email?.split('@').first;
      final extracted = UserDataService.extractFirstName(raw);
      if (extracted.isNotEmpty) return extracted;
    }
    return 'Friend';
  }

  final List<Map<String, dynamic>> _smartReplies = [
    {
      'text': "I'm feeling anxious",
      'icon': Icons.sentiment_dissatisfied_rounded
    },
    {
      'text': 'I had a great day!',
      'icon': Icons.sentiment_very_satisfied_rounded
    },
    {'text': 'I need some support', 'icon': Icons.favorite_border_rounded},
    {'text': "Let's review my week", 'icon': Icons.bar_chart_rounded},
  ];

  String _currentTime() {
    final now = TimeOfDay.now();
    final h = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final m = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty || _isTyping) return;
    final time = _currentTime();
    setState(() {
      _messages.add(_ChatMessage(text: text.trim(), isUser: true, time: time));
      _inputController.clear();
      _isTyping = true;
      _showSmartReplies = false;
    });
    _scrollToBottom();
    _callRag(text.trim());
  }

  Future<void> _callRag(String message) async {
    try {
      // Build recent conversation history for multi-turn RAG context
      final history = _messages
          .where((m) => m.text.isNotEmpty)
          .take(_messages.length - 1)
          .toList();
      final recentHistory =
          (history.length > 6 ? history.sublist(history.length - 6) : history)
              .map((m) => {
                    'role': m.isUser ? 'user' : 'assistant',
                    'content': m.text,
                  })
              .toList();

      final result = await MongoDBService().ragChat(
        message,
        history: recentHistory,
      );
      if (!mounted) return;

      final answer =
          result['answer'] as String? ?? 'I could not generate a response.';
      final sources = (result['sources'] as List<dynamic>? ?? []).map((s) {
        final m = s as Map<String, dynamic>;
        return _SourceRef(
          entryId: m['entry_id'] as String? ?? '',
          entryDate: m['entry_date'] as String? ?? '',
          overallEmotion: m['overall_emotion'] as String? ?? 'neutral',
        );
      }).toList();

      setState(() {
        _isTyping = false;
        _messages.add(_ChatMessage(
          text: answer,
          isUser: false,
          time: _currentTime(),
          sources: sources,
        ));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(_ChatMessage(
          text:
              'I had trouble with the request: ${e.toString().replaceFirst('Exception: ', '')}',
          isUser: false,
          time: _currentTime(),
        ));
      });
    }
    _scrollToBottom();
  }

  void _showSourceDetail(_SourceRef src) async {
    final pal = context.palette;
    DiaryEntry? matchedEntry;
    final entries = UserDataService.instance.entries;
    for (final e in entries) {
      if (e.id == src.entryId) {
        matchedEntry = e;
        break;
      }
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: pal.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final emotion = matchedEntry?.emotion ?? src.overallEmotion;
        final emotionColor = AppColors.getEmotionColor(emotion);
        final dateStr = matchedEntry != null
            ? '${matchedEntry.date} · ${matchedEntry.time}'
            : src.entryDate;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: pal.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: pal.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.bookmark_rounded,
                        color: pal.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Referenced Diary Memory',
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          dateStr,
                          style:
                              TextStyle(color: pal.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: emotionColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(AppColors.getEmotionEmoji(emotion),
                            style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          emotion.toUpperCase(),
                          style: TextStyle(
                            color: emotionColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pal.mutedFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Text(
                  matchedEntry?.text.isNotEmpty == true
                      ? matchedEntry!.text
                      : 'Past diary entry recorded on ${src.entryDate}.',
                  style: TextStyle(
                      color: pal.textPrimary, fontSize: 13, height: 1.45),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (matchedEntry != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pal.primary,
                      foregroundColor: pal.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => InsightScreen(
                            entryId: matchedEntry!.id,
                            entry: matchedEntry,
                          ),
                        ),
                      );
                    },
                    child: const Text('View Full Memory Insight',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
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
              _buildHeader(),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == _messages.length && _isTyping) {
                      return _buildTypingIndicator();
                    }
                    return _buildMessage(_messages[i]);
                  },
                ),
              ),
              if (_showSmartReplies) _buildSmartReplies(),
              _buildInputBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(gradient: pal.headerGradient),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: pal.primaryGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: pal.primary.withValues(alpha: 0.35), blurRadius: 12)
              ],
            ),
            child:
                Icon(Icons.psychology_rounded, color: pal.onPrimary, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Emotional Buddy',
                    style: TextStyle(
                        color: pal.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: AppColors.success, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text('Online · AI Powered',
                        style:
                            TextStyle(color: pal.textSecondary, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.more_vert_rounded, color: pal.textSecondary),
        ],
      ),
    );
  }

  Widget _buildMessage(_ChatMessage msg) {
    final pal = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment:
            msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!msg.isUser) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: pal.primaryGradient,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.psychology_rounded,
                  color: pal.onPrimary, size: 18),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: msg.isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  decoration: BoxDecoration(
                    gradient: msg.isUser ? pal.primaryGradient : null,
                    color: msg.isUser ? null : pal.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(msg.isUser ? 18 : 4),
                      bottomRight: Radius.circular(msg.isUser ? 4 : 18),
                    ),
                    border: msg.isUser ? null : Border.all(color: pal.border),
                    boxShadow: msg.isUser
                        ? [
                            BoxShadow(
                                color: pal.primary.withValues(alpha: 0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 3))
                          ]
                        : [
                            BoxShadow(
                                color: pal.cardShadow,
                                blurRadius: 6,
                                offset: const Offset(0, 2))
                          ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.text,
                        style: TextStyle(
                          color: msg.isUser ? pal.onPrimary : pal.textPrimary,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      if (msg.sources != null && msg.sources!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: msg.sources!.map((src) {
                            final emotion = src.overallEmotion.isNotEmpty
                                ? src.overallEmotion
                                : 'neutral';
                            final emotionColor =
                                AppColors.getEmotionColor(emotion);
                            return GestureDetector(
                              onTap: () => _showSourceDetail(src),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: emotionColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: emotionColor.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.bookmark_rounded,
                                        size: 12, color: emotionColor),
                                    const SizedBox(width: 4),
                                    Text(
                                      src.entryDate,
                                      style: TextStyle(
                                        color: emotionColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Icon(Icons.touch_app_rounded,
                                        size: 11,
                                        color: emotionColor.withValues(
                                            alpha: 0.7)),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Text(msg.time,
                    style: TextStyle(color: pal.textSecondary, fontSize: 11)),
              ],
            ),
          ),
          if (msg.isUser) ...[
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: pal.supportiveGradient,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.person_rounded, color: pal.onPrimary, size: 18),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    final pal = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: pal.primaryGradient,
              borderRadius: BorderRadius.circular(11),
            ),
            child:
                Icon(Icons.psychology_rounded, color: pal.onPrimary, size: 18),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: pal.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(18),
              ),
              border: Border.all(color: pal.border),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartReplies() {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _smartReplies.map((reply) {
            return GestureDetector(
              onTap: () => _sendMessage(reply['text'] as String),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(20),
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
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(reply['icon'] as IconData,
                        color: pal.primary, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      reply['text'] as String,
                      style: TextStyle(color: pal.textPrimary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: pal.surface,
        border: Border(top: BorderSide(color: pal.border)),
        boxShadow: [
          BoxShadow(
            color: pal.cardShadow,
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputController,
              style: TextStyle(color: pal.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: "Share how you're feeling...",
                hintStyle: TextStyle(color: pal.textSecondary, fontSize: 14),
                filled: true,
                fillColor: pal.mutedFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: pal.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: pal.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: pal.primary, width: 1.5),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              ),
              onSubmitted: _sendMessage,
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _sendMessage(_inputController.text),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: pal.primaryGradient,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                      color: pal.primary.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3))
                ],
              ),
              child: Icon(Icons.send_rounded, color: pal.onPrimary, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final delay = i * 0.33;
            var v = (_controller.value - delay) % 1.0;
            if (v < 0) v += 1.0;
            final opacity = (1 - (v * 2 - 1).abs()).clamp(0.2, 1.0);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: pal.textSecondary.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
