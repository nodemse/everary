import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/study/verse_suggestions.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// La difficulté suit la notoriété du verset dans le classement des plus cités.
enum QuizLevel {
  easy(0, 100),
  medium(100, 500),
  hard(500, 1500),
  mine(0, 0);

  const QuizLevel(this.from, this.to);
  final int from;
  final int to;
}

/// Quiz sans fin : le texte d'un verset et trois références.
class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  static const String _levelKey = 'everary_quiz_level';
  final Random _random = Random();

  late QuizLevel _level = QuizLevel.values[(AppSharedPreferences().sharedPreferences.getInt(_levelKey) ?? 0).clamp(0, 3)];
  List<BibleRef> _ranked = [];
  List<({BibleRef ref, String text})> _cards = [];
  /// Versets restant à poser avant de rebattre le paquet.
  List<BibleRef> _deck = [];
  BibleRef? _right;
  String _text = '';
  List<BibleRef> _choices = [];
  BibleRef? _answer;
  int _good = 0;
  int _total = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cards = await EveraryStore.instance.list(EveraryTypes.memoryCard);
    _cards = [
      for (final card in cards)
        if (BibleRef.fromKey(card.text('ref')) case final ref?) (ref: ref, text: card.text('text')),
    ];
    _ranked = await mostQuotedVerses(count: QuizLevel.hard.to);
    await _next();
  }

  List<BibleRef> _pool() {
    if (_level == QuizLevel.mine || _ranked.isEmpty) return [for (final card in _cards) card.ref];
    final from = min(_level.from, _ranked.length - 1);
    return _ranked.sublist(from, min(_level.to, _ranked.length));
  }

  Future<void> _next() async {
    BibleRef? right;
    var text = '';
    // Quelques essais : un verset sans texte est passé
    for (var attempt = 0; attempt < 10 && text.isEmpty; attempt++) {
      if (_deck.isEmpty) _deck = _pool()..shuffle(_random);
      if (_deck.isEmpty) break;
      right = _deck.removeLast();
      text = await right.text();
      if (text.isEmpty) text = _cards.where((c) => c.ref.key == right!.key).map((c) => c.text).join();
    }
    if (!mounted) return;
    setState(() {
      _right = text.isEmpty ? null : right;
      _text = text;
      _answer = null;
      _choices = _right == null ? [] : _choicesFor(_right!);
      _loading = false;
    });
  }

  List<BibleRef> _choicesFor(BibleRef right) {
    final seen = {right.label};
    final wrong = <BibleRef>[];
    final others = [..._pool(), ..._ranked.take(300)]..shuffle(_random);
    // Difficile : les pièges viennent d'abord du même livre
    if (_level == QuizLevel.hard) others.sort((a, b) => (a.book == right.book ? 0 : 1).compareTo(b.book == right.book ? 0 : 1));
    for (final ref in others) {
      if (wrong.length == 2) break;
      if (seen.add(ref.label)) wrong.add(ref);
    }
    for (var offset = 1; wrong.length < 2; offset++) {
      final ref = BibleRef(right.book, right.chapter + offset, right.verse, right.verse);
      if (seen.add(ref.label)) wrong.add(ref);
    }
    return [right, ...wrong]..shuffle(_random);
  }

  Future<void> _setLevel(QuizLevel level) async {
    await AppSharedPreferences().sharedPreferences.setInt(_levelKey, level.index);
    setState(() {
      _level = level;
      _deck = [];
      _good = 0;
      _total = 0;
      _loading = true;
    });
    await _next();
  }

  @override
  Widget build(BuildContext context) {
    final labels = [i18n().quiz_easy, i18n().quiz_medium, i18n().quiz_hard, i18n().quiz_mine];
    final right = _right;
    final answered = _answer != null;
    final good = answered && _answer!.label == right?.label;
    return EveraryPage(
      title: i18n().mem_quiz,
      subTitle: _total == 0 ? null : i18n().quiz_score('$_good', '$_total'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.s8,
            children: [
              for (final level in QuizLevel.values)
                ChoiceChip(label: Text(labels[level.index]), selected: _level == level, onSelected: (_) => _setLevel(level)),
            ],
          ),
          const SizedBox(height: AppSpacing.s20),
          if (_loading)
            getLoadingWidget(Theme.of(context).primaryColor)
          else if (right == null)
            Text(i18n().quiz_empty, textAlign: TextAlign.center, style: TextStyle(color: subduedColor(context)))
          else ...[
            Text(
              i18n().mem_quiz_question,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(_text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.6)),
            const SizedBox(height: AppSpacing.s20),
            for (final choice in _choices)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                    // La bonne réponse en vert, l'erreur choisie en rouge
                    backgroundColor: !answered
                        ? null
                        : choice.label == right.label
                        ? Colors.green.withValues(alpha: 0.2)
                        : choice.label == _answer!.label
                        ? Colors.red.withValues(alpha: 0.2)
                        : null,
                  ),
                  onPressed: answered
                      ? null
                      : () => setState(() {
                          _answer = choice;
                          _total++;
                          if (choice.label == right.label) _good++;
                        }),
                  child: Text(choice.label),
                ),
              ),
            if (answered) ...[
              Text(good ? i18n().mem_good : i18n().mem_wrong(right.label), textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.s8),
              FilledButton(onPressed: _next, child: Text(i18n().mem_next_card)),
            ],
          ],
        ],
      ),
    );
  }
}
