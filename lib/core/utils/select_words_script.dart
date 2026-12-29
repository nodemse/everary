import 'dart:convert';

import 'package:everary/data/everary/bible_ref.dart';

/// Appel JavaScript qui colore [words] dans le document. S'ils désignent un verset (« Jean 3:16 »),
/// seuls les liens qui le citent le sont, et non chaque « Jean » de la page.
String selectWordsScript(List<String> words, {required bool jump}) {
  final reference = BibleRef.parse(words.join(' '));
  final verse = reference?.verse == null ? null : [reference!.book, reference.chapter, reference.verse];
  return 'selectWords(${jsonEncode(words)}, $jump, ${jsonEncode(verse)});';
}
