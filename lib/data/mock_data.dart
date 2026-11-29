class DiaryEntry {
  final String id;
  final String date;
  final String time;
  final String emotion;
  final int confidence;
  final String text;
  final String aiInsight;
  final List<String> tags;
  final String type;

  const DiaryEntry({
    required this.id,
    required this.date,
    required this.time,
    required this.emotion,
    required this.confidence,
    required this.text,
    required this.aiInsight,
    required this.tags,
    required this.type,
  });
}

class MoodDataPoint {
  final String day;
  final double score;
  const MoodDataPoint(this.day, this.score);
}

class EmotionShare {
  final String emotion;
  final double percentage;
  const EmotionShare(this.emotion, this.percentage);
}

const List<DiaryEntry> mockEntries = [
  DiaryEntry(
    id: '1',
    date: '2026-02-23',
    time: '9:30 AM',
    emotion: 'happy',
    confidence: 92,
    text: 'Had an amazing morning walk today! The fresh air and sunshine really lifted my spirits. I felt so connected to the world around me.',
    aiInsight: 'Your morning routine is clearly having a positive impact on your emotional well-being. The connection with nature suggests a healthy mindfulness practice.',
    tags: ['morning', 'exercise', 'nature'],
    type: 'text',
  ),
  DiaryEntry(
    id: '2',
    date: '2026-02-22',
    time: '2:15 PM',
    emotion: 'stressed',
    confidence: 88,
    text: 'The project deadline is approaching and I\'m feeling overwhelmed. There\'s so much to do and I don\'t know where to start.',
    aiInsight: 'Work-related stress is evident in your entry. Breaking tasks into smaller chunks and prioritizing might help regain control.',
    tags: ['work', 'deadline', 'overwhelm'],
    type: 'text',
  ),
  DiaryEntry(
    id: '3',
    date: '2026-02-22',
    time: '6:45 PM',
    emotion: 'excited',
    confidence: 95,
    text: 'My supervisor gave amazing feedback on my research proposal! All the hard work is paying off. I feel so validated and motivated.',
    aiInsight: 'External validation is boosting your confidence. This excitement can be channeled into sustained motivation for your project.',
    tags: ['work', 'achievement', 'motivation'],
    type: 'voice',
  ),
  DiaryEntry(
    id: '4',
    date: '2026-02-21',
    time: '8:00 AM',
    emotion: 'calm',
    confidence: 91,
    text: 'Spent 20 minutes meditating this morning. My mind feels clear and centered. Ready to tackle the day with a peaceful mindset.',
    aiInsight: 'Your meditation practice is showing clear benefits in emotional regulation. The calm state suggests effective stress management.',
    tags: ['meditation', 'mindfulness', 'morning'],
    type: 'text',
  ),
  DiaryEntry(
    id: '5',
    date: '2026-02-20',
    time: '11:30 PM',
    emotion: 'anxious',
    confidence: 87,
    text: 'Can\'t sleep because I\'m worried about tomorrow\'s presentation. What if I forget everything? What if they don\'t like my ideas?',
    aiInsight: 'Pre-performance anxiety is very common. Your self-awareness about these feelings is the first step to managing them effectively.',
    tags: ['presentation', 'sleep', 'worry'],
    type: 'text',
  ),
  DiaryEntry(
    id: '6',
    date: '2026-02-20',
    time: '3:00 PM',
    emotion: 'confident',
    confidence: 93,
    text: 'Practiced my presentation three times and it went really well each time. I know this material inside and out. Feeling ready!',
    aiInsight: 'Preparation is building your confidence. Your shift from anxiety to confidence shows excellent emotional resilience.',
    tags: ['preparation', 'practice', 'confidence'],
    type: 'facial',
  ),
  DiaryEntry(
    id: '7',
    date: '2026-02-19',
    time: '7:30 PM',
    emotion: 'peaceful',
    confidence: 89,
    text: 'Had dinner with family tonight. No phones, just good food and laughter. These moments remind me what truly matters in life.',
    aiInsight: 'Quality family time is nourishing your sense of belonging and peace. These connections are vital for long-term emotional health.',
    tags: ['family', 'connection', 'gratitude'],
    type: 'text',
  ),
];

const List<MoodDataPoint> mockMoodTrends = [
  MoodDataPoint('Mon', 72),
  MoodDataPoint('Tue', 68),
  MoodDataPoint('Wed', 85),
  MoodDataPoint('Thu', 78),
  MoodDataPoint('Fri', 92),
  MoodDataPoint('Sat', 88),
  MoodDataPoint('Sun', 76),
];

const List<EmotionShare> mockEmotionDistribution = [
  EmotionShare('Happy', 30),
  EmotionShare('Calm', 25),
  EmotionShare('Anxious', 15),
  EmotionShare('Excited', 20),
  EmotionShare('Stressed', 10),
];

const Map<String, dynamic> todayInsight = {
  'summary': "You're showing remarkable emotional resilience this week! Your mood has been consistently positive.",
  'dominantEmotion': 'happy',
  'stability': 85,
  'message': 'Your emotional patterns suggest healthy coping mechanisms and strong self-awareness.',
};

const Map<String, List<String>> copingTips = {
  'anxious': [
    'Try 4-7-8 breathing: inhale 4s, hold 7s, exhale 8s',
    'Take a short walk outside to clear your head',
    'Write down your worries to externalize them',
    'Practice progressive muscle relaxation',
  ],
  'sad': [
    'Reach out to a trusted friend or family member',
    'Engage in a hobby you enjoy',
    'Practice self-compassion affirmations',
    'Listen to uplifting music or a favorite playlist',
  ],
  'stressed': [
    'Break tasks into smaller, manageable chunks',
    'Take regular 5-minute breaks between tasks',
    'Use a prioritization matrix for your to-dos',
    'Try guided meditation for 10 minutes',
  ],
  'angry': [
    'Count to 10 slowly before responding',
    'Physical exercise to release built-up tension',
    'Write about what triggered you in your diary',
    'Practice empathy by seeing the other perspective',
  ],
  'lonely': [
    'Reach out to someone you haven\'t talked to recently',
    'Join a community group or online club',
    'Volunteer for a local cause you care about',
    'Practice loving-kindness meditation',
  ],
};

const List<String> aiResponses = [
  "I hear you. It sounds like you're going through a lot right now. Would you like to talk more about what's on your mind?",
  "Your feelings are completely valid. Let's explore what might be causing this together, step by step.",
  "I'm here for you. Sometimes just expressing our emotions can bring clarity and a sense of relief.",
  "That must have been challenging. How are you feeling about it now, in this moment?",
  "Thank you for sharing that with me. Your self-awareness is truly remarkable and that's a real strength.",
];
