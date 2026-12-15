import 'package:material_ui/material_ui.dart';

import 'package:everary/app/everary_app.dart';
import 'package:everary/app/shell/main_page.dart';
import 'package:everary/features/bible/pages/bible_page.dart';
// Import des pages et de leurs State respectifs
import 'package:everary/features/home/pages/home_page.dart';
import 'package:everary/features/library/pages/library_page.dart';
import 'package:everary/features/personal/pages/personal_page.dart';
import 'package:everary/features/predication/pages/predication_page.dart';
import 'package:everary/features/workship/pages/workship_page.dart';

enum PageType {
  home,
  bible,
  library,
  workShip,
  predication,
  personal,
}

class GlobalKeyService {
  // Singleton instance
  static final GlobalKeyService _instance = GlobalKeyService._internal();
  factory GlobalKeyService() => _instance;
  GlobalKeyService._internal();

  /// Global key pour l'application principale
  static final GlobalKey<EveraryAppState> everaryAppKey = GlobalKey<EveraryAppState>();
  static final GlobalKey<MainPageState> mainPageKey = GlobalKey<MainPageState>();

  /// Navigator racine (go_router) : permet d'ouvrir un dialog même si la page principale n'est jamais
  /// apparue (démarrage bloqué) — utilisé pour que la mise à jour reste toujours possible.
  static final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  /// Clé actuellement sélectionnée (ex : pour effectuer une action ciblée sur la page active)
  static GlobalKey<State<StatefulWidget>>? currentPageKey;

  /// Toutes les clés des pages dans l’ordre défini par PageType
  static final Map<PageType, GlobalKey> _pageKeys = {
    PageType.home: GlobalKey<HomePageState>(),
    PageType.bible: GlobalKey<BiblePageState>(),
    PageType.library: GlobalKey<LibraryPageState>(),
    PageType.workShip: GlobalKey<WorkShipPageState>(),
    PageType.predication: GlobalKey<PredicationPageState>(),
    PageType.personal: GlobalKey<PersonalPageState>(),
  };

  /// Accès typé aux GlobalKeys par page
  static GlobalKey<HomePageState> get homeKey => _pageKeys[PageType.home]! as GlobalKey<HomePageState>;
  static GlobalKey<BiblePageState> get bibleKey => _pageKeys[PageType.bible]! as GlobalKey<BiblePageState>;
  static GlobalKey<LibraryPageState> get libraryKey => _pageKeys[PageType.library]! as GlobalKey<LibraryPageState>;
  static GlobalKey<WorkShipPageState> get workShipKey => _pageKeys[PageType.workShip]! as GlobalKey<WorkShipPageState>;
  static GlobalKey<PredicationPageState> get predicationKey => _pageKeys[PageType.predication]! as GlobalKey<PredicationPageState>;
  static GlobalKey<PersonalPageState> get personalKey => _pageKeys[PageType.personal]! as GlobalKey<PersonalPageState>;

  /// Récupère une clé générique par type
  static GlobalKey<T> getKey<T extends State<StatefulWidget>>(PageType type) {
    return _pageKeys[type]! as GlobalKey<T>;
  }

  /// Définit dynamiquement la page actuellement visible
  static void setCurrentPage(GlobalKey globalKey) {
    currentPageKey = globalKey;
  }

  /// Optionnel : récupère la liste complète (utile si tu veux les injecter quelque part)
  static List<GlobalKey> get allPageKeys => _pageKeys.values.toList();
}
