import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/study/verse_suggestions.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Jours avant la prochaine révision, selon la boîte (répétition espacée).
const List<int> _intervals = [0, 1, 2, 4, 7, 15, 30, 60];

String _day(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

/// Ajoute un verset à apprendre (sans doublon).
Future<void> addMemoryCard(BibleRef ref) async {
  final cards = await EveraryStore.instance.list(EveraryTypes.memoryCard);
  if (cards.any((c) => c.text('ref') == ref.key)) return;
  final text = await ref.text();
  await EveraryStore.instance.save(
    EveraryItem(type: EveraryTypes.memoryCard, date: _day(DateTime.now()), data: {'ref': ref.key, 'text': text, 'box': 0}),
  );
}

bool _isDue(EveraryItem card) => (card.date ?? '').compareTo(_day(DateTime.now())) <= 0;

class MemorizePage extends StatelessWidget {
  const MemorizePage({super.key});

  Future<void> _add(BuildContext context) async {
    final values = await showEveraryForm(
      context,
      title: i18n().mem_add,
      fields: [FormFieldSpec('ref', i18n().mem_reference, required: true)],
    );
    if (values == null) return;
    final ref = BibleRef.parse('${values['ref']}');
    if (ref == null || ref.verse == null) {
      showBottomMessage(i18n().mem_bad_reference);
      return;
    }
    await addMemoryCard(ref);
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().mem_title,
      subTitle: i18n().mem_subtitle,
      onAdd: () => _add(context),
      body: EveraryListBuilder<List<EveraryItem>>(
        load: () => EveraryStore.instance.list(EveraryTypes.memoryCard),
        builder: (context, cards) {
          final known = {for (final card in cards) card.text('ref')};
          final due = cards.where(_isDue).toList();
          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              if (cards.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.s20),
                  child: Text(i18n().mem_empty, textAlign: TextAlign.center, style: TextStyle(color: subduedColor(context))),
                ),
              if (cards.isNotEmpty) Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: FilledButton.icon(
                  icon: const Icon(JwIcons.play),
                  label: Text(due.isEmpty ? i18n().mem_review_all : i18n().mem_review('${due.length}')),
                  onPressed: () => showPage(ReviewPage(cards: (due.isEmpty ? [...cards] : due)..shuffle())),
                ),
              ),
              if (cards.isNotEmpty) Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                child: OutlinedButton.icon(
                  icon: const Icon(JwIcons.bible_quote),
                  label: Text(i18n().mem_quiz),
                  onPressed: () => showPage(ReviewPage(cards: [...cards]..shuffle(), quiz: true)),
                ),
              ),
              for (final card in cards)
                EveraryTile(
                  title: BibleRef.fromKey(card.text('ref'))?.label ?? card.text('ref'),
                  subtitle: _isDue(card)
                      ? i18n().mem_due
                      : i18n().mem_next(DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(card.dateTime!)),
                  icon: JwIcons.bible_quote,
                  dense: true,
                  onTap: () => showPage(ReviewPage(cards: [card])),
                  trailing: EveraryMenu(
                    entries: {
                      i18n().rp_read: () => BibleRef.fromKey(card.text('ref'))?.open(),
                      i18n().action_delete: () => EveraryStore.instance.delete(card.guid),
                    },
                  ),
                ),
              VerseSuggestions(known: known),
            ],
          );
        },
      ),
    );
  }
}

enum _Mode { card, blanks, initials, quiz }

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.cards, this.quiz = false});
  final List<EveraryItem> cards;
  final bool quiz;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int _index = 0;
  late _Mode _mode = widget.quiz ? _Mode.quiz : _Mode.card;
  /// Les trois références proposées par le quiz, dans le désordre.
  List<BibleRef> _choices = [];
  BibleRef? _answer;
  /// Autres références connues, pour les mauvaises réponses.
  List<BibleRef> _others = [];
  bool _revealed = false;
  final Set<int> _shownWords = {};
  Set<int> _hidden = {};

  @override
  void initState() {
    super.initState();
    _prepare();
    _loadOthers();
  }

  Future<void> _loadOthers() async {
    final cards = await EveraryStore.instance.list(EveraryTypes.memoryCard);
    final quoted = await mostQuotedVerses();
    if (!mounted) return;
    setState(() {
      _others = [...cards.map((c) => BibleRef.fromKey(c.text('ref'))).nonNulls, ...quoted];
      _prepareChoices();
    });
  }

  void _prepareChoices() {
    _answer = null;
    _choices = [];
    if (_index >= widget.cards.length) return;
    final right = BibleRef.fromKey(widget.cards[_index].text('ref'));
    if (right == null) return;
    final random = Random();
    final seen = {right.label};
    final wrong = <BibleRef>[];
    for (final ref in [..._others]..shuffle(random)) {
      if (wrong.length == 2) break;
      if (seen.add(ref.label)) wrong.add(ref);
    }
    // Sans Bible ni autres cartes : des références voisines
    for (var offset = 1; wrong.length < 2; offset++) {
      final ref = BibleRef(right.book, right.chapter + offset, right.verse, right.verse);
      if (seen.add(ref.label)) wrong.add(ref);
    }
    _choices = [right, ...wrong]..shuffle(random);
  }

  List<String> get _words => widget.cards[_index].text('text').split(' ');

  void _prepare() {
    _revealed = false;
    _shownWords.clear();
    _prepareChoices();
    if (_index >= widget.cards.length) return;
    final indexes = List<int>.generate(_words.length, (i) => i)..shuffle(Random());
    // Plus la carte est connue, plus il y a de trous
    final box = widget.cards[_index].integer('box');
    final ratio = (0.25 + box * 0.12).clamp(0.25, 0.85);
    _hidden = indexes.take((_words.length * ratio).round()).toSet();
  }

  Future<void> _grade(bool known) async {
    final card = widget.cards[_index];
    final box = known ? (card.integer('box') + 1).clamp(0, _intervals.length - 1) : 0;
    card.data['box'] = box;
    card.date = _day(DateTime.now().add(Duration(days: _intervals[box])));
    await EveraryStore.instance.save(card);
    if (!mounted) return;
    setState(() {
      _index++;
      _prepare();
    });
  }

  Widget _content(BuildContext context) {
    const style = TextStyle(fontSize: 20, height: 1.6);
    final words = _words;
    if (_revealed) return Text(words.join(' '), style: style, textAlign: TextAlign.center);
    switch (_mode) {
      case _Mode.quiz:
        return Text(words.join(' '), style: style, textAlign: TextAlign.center);
      case _Mode.card:
        return const Text('…', style: style);
      case _Mode.initials:
        return Text(
          words.map((w) => w.replaceAllMapped(RegExp(r'(\p{L})(\p{L}+)', unicode: true), (m) => '${m[1]}${'·' * m[2]!.length}')).join(' '),
          style: style,
          textAlign: TextAlign.center,
        );
      case _Mode.blanks:
        return Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 5,
              runSpacing: 6,
              children: [
                for (var i = 0; i < words.length; i++)
                  if (_hidden.contains(i) && !_shownWords.contains(i))
                    InkWell(
                      onTap: () => setState(() => _shownWords.add(i)),
                      child: Container(
                        width: (words[i].length * 10.0).clamp(26, 120),
                        height: 32,
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: Theme.of(context).primaryColor, width: 2)),
                        ),
                      ),
                    )
                  else
                    Text(words[i], style: style),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Text(i18n().mem_tap_word, style: TextStyle(color: subduedColor(context), fontSize: 12)),
          ],
        );
    }
  }

  List<Widget> _quizAnswers(BuildContext context) {
    final right = BibleRef.fromKey(widget.cards[_index].text('ref'));
    final answered = _answer != null;
    final good = answered && _answer!.label == right?.label;
    return [
      for (final choice in _choices)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                // La bonne réponse en vert, l'erreur choisie en rouge
                backgroundColor: !answered
                    ? null
                    : choice.label == right?.label
                    ? Colors.green.withValues(alpha: 0.2)
                    : choice.label == _answer!.label
                    ? Colors.red.withValues(alpha: 0.2)
                    : null,
              ),
              onPressed: answered ? null : () => setState(() => _answer = choice),
              child: Text(choice.label),
            ),
          ),
        ),
      if (answered) ...[
        Text(good ? i18n().mem_good : i18n().mem_wrong(right?.label ?? '')),
        const SizedBox(height: AppSpacing.s8),
        FilledButton(onPressed: () => _grade(good), child: Text(i18n().mem_next_card)),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final finished = _index >= widget.cards.length;
    return EveraryPage(
      title: i18n().mem_title,
      subTitle: finished ? null : '${_index + 1} / ${widget.cards.length}',
      body: finished
          ? Center(child: Text(i18n().mem_finished, style: const TextStyle(fontSize: 20)))
          : Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Column(
                children: [
                  Wrap(
                    spacing: AppSpacing.s8,
                    children: [
                      for (final (mode, label) in [
                        (_Mode.card, i18n().mem_cards),
                        (_Mode.blanks, i18n().mem_blanks),
                        (_Mode.initials, i18n().mem_initials),
                        (_Mode.quiz, i18n().mem_quiz),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: _mode == mode,
                          onSelected: (_) => setState(() {
                            _mode = mode;
                            _revealed = false;
                            _shownWords.clear();
                            _prepareChoices();
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s20),
                  Text(
                    _mode == _Mode.quiz ? i18n().mem_quiz_question : BibleRef.fromKey(widget.cards[_index].text('ref'))?.label ?? '',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Expanded(child: Center(child: SingleChildScrollView(child: _content(context)))),
                  if (_mode == _Mode.quiz)
                    ..._quizAnswers(context)
                  else if (!_revealed)
                    FilledButton(onPressed: () => setState(() => _revealed = true), child: Text(i18n().mem_show))
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton(onPressed: () => _grade(false), child: Text(i18n().mem_again)),
                        const SizedBox(width: AppSpacing.s12),
                        FilledButton(onPressed: () => _grade(true), child: Text(i18n().mem_known)),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}
