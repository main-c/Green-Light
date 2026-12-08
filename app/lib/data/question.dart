import 'dart:convert';

/// Section of a question, matching the two sections of the real G1 test.
enum Section { signs, rules }

/// Supported UI / content languages.
enum Lang { fr, en }

/// The text of a question in one language.
class LocalizedQuestion {
  final String text; // may be empty for "what does this sign mean?" questions
  final List<String> answers;
  final int correct;

  const LocalizedQuestion({
    required this.text,
    required this.answers,
    required this.correct,
  });

  factory LocalizedQuestion.fromJson(Map<String, dynamic> j) =>
      LocalizedQuestion(
        text: (j['q'] as String?) ?? '',
        answers: List<String>.from(j['answers'] as List),
        correct: j['correct'] as int,
      );

  String get correctAnswer => answers[correct];
}

/// A question of the bank. Adding new questions = adding entries to
/// assets/data/questions.json with this schema; `image` and either language
/// are optional (the app falls back to the other language).
class Question {
  final String id;
  final Section category;
  final int? chapter;
  final String? image;
  final Map<Lang, LocalizedQuestion> texts;

  const Question({
    required this.id,
    required this.category,
    required this.texts,
    this.chapter,
    this.image,
  });

  factory Question.fromJson(Map<String, dynamic> j) {
    final texts = <Lang, LocalizedQuestion>{};
    for (final l in Lang.values) {
      final block = j[l.name];
      if (block is Map<String, dynamic>) {
        texts[l] = LocalizedQuestion.fromJson(block);
      }
    }
    if (texts.isEmpty) {
      throw FormatException('Question ${j['id']} has no text');
    }
    return Question(
      id: j['id'] as String,
      category: j['category'] == 'signs' ? Section.signs : Section.rules,
      chapter: j['chapter'] as int?,
      image: j['image'] as String?,
      texts: texts,
    );
  }

  /// Text in [lang], falling back to any available language.
  LocalizedQuestion inLang(Lang lang) => texts[lang] ?? texts.values.first;

  bool hasLang(Lang lang) => texts.containsKey(lang);
}

List<Question> parseQuestionBank(String json) {
  final data = jsonDecode(json) as Map<String, dynamic>;
  return (data['questions'] as List)
      .map((e) => Question.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}
