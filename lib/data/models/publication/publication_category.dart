import 'package:everary/core/ui/icons.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/i18n/localization.dart';
import 'package:material_ui/material_ui.dart';

class PublicationCategory {
  static final List<PublicationCategory> _categories = [];

  final int id;
  final List<String> symbols;
  final String type;
  final String? type2;
  final IconData icon;
  final String iconStyleClass;
  final bool hasYears;

  PublicationCategory._({
    required this.id,
    required this.symbols,
    required this.type,
    this.type2,
    required this.icon,
    required this.iconStyleClass,
    required this.hasYears,
  });

  /// Initialise les catégories si ce n’est pas déjà fait
  static void initialize() {
    if (_categories.isNotEmpty) return;

    _categories.addAll([
      PublicationCategory._(id: 1, symbols: ['bi'], type: 'Bible', icon: JwIcons.bible, iconStyleClass: "bible", hasYears: false),
      PublicationCategory._(id: 2, symbols: ['bk', 'gloss'], type: 'Book', type2: 'Glossary', icon: JwIcons.book_stack, iconStyleClass: "book-stack", hasYears: false),
      PublicationCategory._(id: 4, symbols: ['brch'], type: 'Brochure', type2: 'Booklet', icon: JwIcons.brochure_stack, iconStyleClass: "brochure-stack", hasYears: false),
      PublicationCategory._(id: 10, symbols: ['trct'], type: 'Tract', icon: JwIcons.tract_stack, iconStyleClass: "tract-stack", hasYears: false),
      PublicationCategory._(id: 22, symbols: ['web'], type: 'Web', icon: JwIcons.article_stack, iconStyleClass: "article-stack", hasYears: false),
      PublicationCategory._(id: 14, symbols: ['w'], type: 'Watchtower', icon: JwIcons.watchtower, iconStyleClass: "watchtower", hasYears: true),
      PublicationCategory._(id: 13, symbols: ['g'], type: 'Awake!', icon: JwIcons.awake_exclamation_mark, iconStyleClass: "awake-exclamation-mark", hasYears: true),
      PublicationCategory._(id: 30, symbols: ['mwb'], type: 'Meeting Workbook', icon: JwIcons.meeting_workbook_stack, iconStyleClass: "meeting-workbook-stack", hasYears: true),
      PublicationCategory._(id: 7, symbols: ['km'], type: 'Kingdom Ministry', icon: JwIcons.kingdom_ministry, iconStyleClass: "kingdom-ministry", hasYears: true),
      PublicationCategory._(id: 31, symbols: ['pgm'], type: 'Program', icon: JwIcons.clock, iconStyleClass: "clock", hasYears: false),
      PublicationCategory._(id: 6, symbols: ['dx'], type: 'Index', icon: JwIcons.publications_pile, iconStyleClass: "publications-pile", hasYears: false),
      PublicationCategory._(id: 0, symbols: ['talk'], type: 'Talk', icon: JwIcons.document_speaker, iconStyleClass: "document-speaker", hasYears: false),
      PublicationCategory._(id: 17, symbols: ['manual'], type: 'Manual/Guidelines', icon: JwIcons.checklist, iconStyleClass: "checklist", hasYears: false),
      PublicationCategory._(id: 3, symbols: ['manual'], type: 'Information Packet', icon: JwIcons.information_packet, iconStyleClass: "information-packet", hasYears: false),
      PublicationCategory._(id: 5, symbols: ['fm'], type: 'Form', icon: JwIcons.text_pencil, iconStyleClass: "text-pencil", hasYears: false),
      PublicationCategory._(id: 8, symbols: ['lt'], type: 'Letter', icon: JwIcons.envelope, iconStyleClass: "envelope", hasYears: false),
      PublicationCategory._(id: -1, symbols: ['conv'], type: 'Convention', icon: JwIcons.arena, iconStyleClass: "arena", hasYears: false),
    ]);
  }

  static List<PublicationCategory> get all => _categories;

  // Méthode getName asynchrone (avec await)
  Future<String> getNameAsync(Locale locale) async {
    final AppLocalizations appLocalizations = await i18nLocale(locale);

    switch (type) {
      case 'Bible':
        return appLocalizations.pub_type_bibles;
      case 'Book':
        return appLocalizations.pub_type_books;
      case 'Brochure':
        return appLocalizations.pub_type_brochures_booklets;
      case 'Tract':
        return appLocalizations.pub_type_tracts;
      case 'Web':
        return appLocalizations.pub_type_web;
      case 'Watchtower':
        return appLocalizations.pub_type_watchtower;
      case 'Awake!':
        return appLocalizations.pub_type_awake;
      case 'Meeting Workbook':
        return appLocalizations.pub_type_meeting_workbook;
      case 'Kingdom Ministry':
        return appLocalizations.pub_type_kingdom_ministry;
      case 'Program':
        return appLocalizations.pub_type_programs;
      case 'Index':
        return appLocalizations.pub_type_index;
      case 'Talk':
        return appLocalizations.pub_type_talks;
      case 'Manual/Guidelines':
        return appLocalizations.pub_type_manuals_guidelines;
      case 'Information Packet':
        return appLocalizations.pub_type_information_packets;
      case 'Form':
        return appLocalizations.pub_type_forms;
      case 'Letter':
        return appLocalizations.pub_type_letters;
      case 'Convention':
        return appLocalizations.label_convention_releases;
      default:
        return '';
    }
  }

  String getName() {
    switch (type) {
      case 'Bible': return i18n().pub_type_bibles;
      case 'Book': return i18n().pub_type_books;
      case 'Brochure': return i18n().pub_type_brochures_booklets;
      case 'Tract': return i18n().pub_type_tracts;
      case 'Web': return i18n().pub_type_web;
      case 'Watchtower': return i18n().pub_type_watchtower;
      case 'Awake!': return i18n().pub_type_awake;
      case 'Meeting Workbook': return i18n().pub_type_meeting_workbook;
      case 'Kingdom Ministry': return i18n().pub_type_kingdom_ministry;
      case 'Program': return i18n().pub_type_programs;
      case 'Index': return i18n().pub_type_index;
      case 'Talk': return i18n().pub_type_talks;
      case 'Manual/Guidelines': return i18n().pub_type_manuals_guidelines;
      case 'Information Packet': return i18n().pub_type_information_packets;
      case 'Form': return i18n().pub_type_forms;
      case 'Letter': return i18n().pub_type_letters;
      case 'Convention': return i18n().label_convention_releases;
      default: return '';
    }
  }
}
