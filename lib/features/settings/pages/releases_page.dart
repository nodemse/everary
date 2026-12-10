import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:intl/intl.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/app/startup/auto_update.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// AppBar qui se replie (hauteur -> 0) sans jamais modifier la taille du
/// contenu : elle est dans le Stack d'AppPage, donc aucun re-layout de la liste
/// (c'est ce re-layout qui causait les saccades / boucles de scroll).
class _CollapsibleAppBar extends StatelessWidget implements PreferredSizeWidget {
  final ValueListenable<bool> visible;
  final Widget child;

  const _CollapsibleAppBar({required this.visible, required this.child});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: visible,
      child: child,
      builder: (context, isVisible, child) {
        return IgnorePointer(
          ignoring: !isVisible,
          child: ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: isVisible ? 1.0 : 0.0),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: child,
              builder: (context, factor, child) => Align(
                alignment: Alignment.topCenter,
                heightFactor: factor,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class ReleasesPage extends StatefulWidget {
  const ReleasesPage({super.key});

  @override
  _ReleasesPageState createState() {
    return _ReleasesPageState();
  }
}

class _ReleasesPageState extends State<ReleasesPage> {
  final releases = ValueNotifier<List<dynamic>>([]);
  final TextEditingController _searchController = TextEditingController();
  String _selectedVersion = '';

  // --- Gestion du masquage AppBar / barre de navigation ---
  final ValueNotifier<bool> _controlsVisible = ValueNotifier<bool>(true);

  // Distance cumulée (dans un même sens) avant de basculer l'état des barres
  static const double _scrollToggleThreshold = 32.0;
  double _scrollAccum = 0;

  void _setControls(bool visible) {
    if (_controlsVisible.value == visible) return;
    _controlsVisible.value = visible;
    GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(
      visible,
      isWebview: true,
    );
  }

  bool _onScrollNotification(ScrollNotification n) {
    // Sur desktop (Windows, etc.) les barres restent toujours affichées
    if (isDesktop()) return false;
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is! ScrollUpdateNotification) return false;

    final m = n.metrics;

    // En haut de la liste (ou overscroll iOS) : toujours visible
    if (m.pixels <= 0) {
      _scrollAccum = 0;
      _setControls(true);
      return false;
    }

    // Ignore le rebond en bas de liste
    if (m.pixels >= m.maxScrollExtent) return false;

    final delta = n.scrollDelta ?? 0;
    if (delta == 0) return false;

    // Changement de sens : on repart de zéro
    if (_scrollAccum != 0 && delta.sign != _scrollAccum.sign) _scrollAccum = 0;
    _scrollAccum += delta;

    if (_scrollAccum > _scrollToggleThreshold) {
      _setControls(false);
      _scrollAccum = 0;
    } else if (_scrollAccum < -_scrollToggleThreshold) {
      _setControls(true);
      _scrollAccum = 0;
    }
    return false;
  }

  // Compare deux versions segment par segment, numériquement (1.4.10 > 1.4.9)
  int _compareVersions(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = pa.length > pb.length ? pa.length : pb.length;

    for (int i = 0; i < len; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  @override
  void initState() {
    super.initState();
    fetchReleases();
    _searchController.addListener(_filterReleases);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterReleases);
    _searchController.dispose();
    _controlsVisible.dispose();
    releases.dispose();
    super.dispose();
  }

  Future<void> fetchReleases() async {
    // Le CHANGELOG est déjà du plus récent au plus ancien
    releases.value = await EveraryAutoUpdater.getAllReleases();
    if (mounted) setState(() {});
  }

  void _filterReleases() {
    setState(() {});
  }

  // Feuille de sélection de version (mobile portrait) : grandes zones tactiles
  void _showVersionPicker(BuildContext context, List<String> versions) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      builder: (sheetContext) {
        final all = ['', ...versions];
        return SafeArea(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: all.length,
            itemBuilder: (_, i) {
              final v = all[i];
              final selected = _selectedVersion == v;
              return ListTile(
                minVerticalPadding: 14,
                leading: Icon(
                  v.isEmpty ? JwIcons.folder_open : JwIcons.tag,
                  color: selected ? theme.primaryColor : Colors.grey,
                ),
                title: Text(
                  v.isEmpty ? i18n().releases_all_versions : v,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    color: selected ? theme.primaryColor : null,
                  ),
                ),
                trailing: selected ? Icon(Icons.check, color: theme.primaryColor) : null,
                onTap: () {
                  setState(() => _selectedVersion = v);
                  Navigator.pop(sheetContext);
                },
              );
            },
          ),
        );
      },
    );
  }

  // Barre de filtre de version (mobile portrait), placée dans le scroll
  Widget _buildVersionBar(BuildContext context, List<String> versions, bool isDark, ThemeData theme) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showVersionPicker(context, versions),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(JwIcons.tag, size: 18, color: theme.primaryColor),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  _selectedVersion.isEmpty ? i18n().releases_all_versions : _selectedVersion,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: theme.primaryColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.arrow_drop_down, color: theme.primaryColor),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double contentpadding = AppDimensions.getContentPadding();
    final double topSystemPadding = AppDimensions.getTopPadding();
    final double bottomSystemPadding = AppDimensions.getBottomPadding();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    final double screenWidth = MediaQuery.sizeOf(context).width;
    // Mode étroit (mobile en portrait) : le panneau latéral devient une barre de filtres
    final bool isNarrow = screenWidth < 700;
    final bool isLargeScreen = isDesktop() && screenWidth >= kLargeScreenWidth;

    // Avec isWebview = true, AppPage n'ajoute plus de padding : la page gère elle-même
    // l'espace sous l'AppBar (qui est en Stack par-dessus) et au-dessus de la nav bar.
    final double topInset = isDesktop()
        ? (kNavigationBarWidth + topSystemPadding)
        : (kToolbarHeight + topSystemPadding);
    final double bottomInset = isLargeScreen ? 0 : (bottomSystemPadding + kBottomNavigationBarHeight);

    final List<String> uniqueVersions = releases.value
        .map<String>((r) => r['version'].toString())
        .where((v) => v.isNotEmpty) // entrées du journal de développement (sans numéro)
        .toSet()
        .toList();
    uniqueVersions.sort((a, b) => _compareVersions(b, a)); // décroissant

    final rawQuery = _searchController.text.toLowerCase();
    final query = removeDiacritics(rawQuery);

    List<dynamic> baseList = releases.value;
    if (_selectedVersion.isNotEmpty) {
      baseList = baseList.where((release) => release['version'] == _selectedVersion).toList();
    }

    final displayList = query.isEmpty
        ? baseList
        : baseList.where((release) {
            final version = removeDiacritics(release['version'].toString().toLowerCase());
            final changelog = removeDiacritics(release['changelog'].toString().toLowerCase());
            final timestamp = removeDiacritics(release['timestamp'].toString().toLowerCase());

            return version.contains(query) ||
                changelog.contains(query) ||
                timestamp.contains(query);
          }).toList();

    return AppPage(
      isWebview: true,
      appBar: _CollapsibleAppBar(
        visible: _controlsVisible,
        child: MainAppBar(title: i18n().releases_title),
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // --- SIDE PANEL GAUCHE (tablette / paysage / desktop) ---
          if (!isNarrow)
            Container(
              width: 240,
              decoration: BoxDecoration(
                color: isDark ? AppColors.grey1E1E1E : Colors.grey[100],
              ),
              child: ListView(
                padding: EdgeInsets.only(top: topInset, bottom: bottomInset + contentpadding + 24),
                children: [
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      selected: _selectedVersion.isEmpty,
                      selectedTileColor: theme.primaryColor.withValues(alpha: 0.15),
                      leading: Icon(
                        JwIcons.folder_open,
                        color: _selectedVersion.isEmpty ? theme.primaryColor : Colors.grey,
                      ),
                      title: Text(
                        i18n().releases_all_versions,
                        style: TextStyle(
                          fontWeight: _selectedVersion.isEmpty ? FontWeight.bold : FontWeight.normal,
                          color: _selectedVersion.isEmpty ? theme.primaryColor : null,
                        ),
                      ),
                      onTap: () {
                        setState(() {
                          _selectedVersion = '';
                        });
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ...uniqueVersions.map((version) {
                    final isSelected = _selectedVersion == version;
                    return Column(
                      children: [
                        Material(
                          color: Colors.transparent,
                          child: ListTile(
                            selected: isSelected,
                            selectedTileColor: theme.primaryColor.withValues(alpha: 0.15),
                            leading: Icon(
                              JwIcons.tag,
                              size: 18,
                              color: isSelected ? theme.primaryColor : Colors.grey,
                            ),
                            title: Text(
                              version,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? theme.primaryColor : null,
                              ),
                            ),
                            onTap: () {
                              setState(() {
                                _selectedVersion = version;
                              });
                            },
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                      ],
                    );
                  }),
                ],
              ),
            ),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: releases,
              builder: (context, value, child) {
                if (value.isEmpty && _searchController.text.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.only(top: topInset, bottom: bottomInset),
                    child: getLoadingWidget(theme.primaryColor),
                  );
                }

                return Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: kMaxMenuItemWidth),
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScrollNotification,
                      child: CustomScrollView(
                        slivers: [
                          // Espace sous l'AppBar (qui est en Stack par-dessus le contenu)
                          SliverToBoxAdapter(child: SizedBox(height: topInset)),

                          // --- FILTRE DE VERSION (mobile portrait) ---
                          if (isNarrow)
                            SliverToBoxAdapter(
                              child: _buildVersionBar(context, uniqueVersions, isDark, theme),
                            ),

                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(contentpadding),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _searchController,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: i18n().search_bar_search,
                                        hintStyle: TextStyle(color: greyColor),
                                        prefixIcon: Icon(JwIcons.magnifying_glass, color: greyColor),
                                        suffixIcon: _searchController.text.isNotEmpty
                                            ? IconButton(
                                                icon: Icon(Icons.clear, size: 18, color: greyColor),
                                                onPressed: () {
                                                  _searchController.clear();
                                                },
                                              )
                                            : null,
                                        contentPadding: const EdgeInsets.all(AppSpacing.s10),
                                        visualDensity: VisualDensity.compact,
                                        border: UnderlineInputBorder(
                                          borderSide: BorderSide(color: greyColor),
                                        ),
                                        enabledBorder: UnderlineInputBorder(
                                          borderSide: BorderSide(color: greyColor),
                                        ),
                                        focusedBorder: UnderlineInputBorder(
                                          borderSide: BorderSide(color: greyColor),
                                        ),
                                      ),
                                      style: TextStyle(
                                        color: isDark ? AppColors.white : AppColors.black,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (displayList.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(JwIcons.magnifying_glass, size: 48, color: Colors.grey),
                                    const SizedBox(height: AppSpacing.s16),
                                    Text(
                                      i18n().search_results_none,
                                      style: const TextStyle(color: Colors.grey, fontSize: 16),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  if (index.isOdd) {
                                    return const Divider(color: Colors.grey);
                                  }

                                  final itemIndex = index ~/ 2;
                                  final release = displayList[itemIndex];
                                  final String formatDate = DateFormat('dd/MM/yyyy').format(
                                    DateTime.parse(release['timestamp']),
                                  );

                                  String changelogText = release['changelog'].toString();

                                  // Surlignage dynamique insensible aux diacritiques via les balises <mark> prises en charge par GptMarkdown
                                  if (query.isNotEmpty) {
                                    try {
                                      final cleanOriginal = removeDiacritics(changelogText.toLowerCase());
                                      int idx = cleanOriginal.indexOf(query);
                                      if (idx != -1) {
                                        String actualWord = changelogText.substring(idx, (idx + query.length).clamp(0, changelogText.length));
                                        changelogText = changelogText.replaceAll(RegExp(RegExp.escape(actualWord), caseSensitive: false), '<mark>$actualWord</mark>');
                                      }
                                    } catch (_) {}
                                  }

                                  return Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      title: Text(
                                        release['version'].toString().isEmpty
                                            ? formatDate
                                            : '${i18n().settings_application_version} : ${release['version']} - ($formatDate)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: isNarrow ? 18 : 22,
                                        ),
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: AppSpacing.s8, bottom: AppSpacing.s12),
                                        child: GptMarkdown(
                                          changelogText,
                                          textScaler: const TextScaler.linear(1.1),
                                          style: TextStyle(
                                            color: isDark ? AppColors.greyD8D8D8 : AppColors.black,
                                          ),
                                          styleSheet: GptMarkdownStyleSheet(
                                            heading: HeadingStyle(
                                              textStyle: TextStyle(
                                                color: isDark ? AppColors.white : AppColors.black,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          inlinePatterns: [
                                            InlinePattern(
                                              pattern: RegExp(r'<mark>(.*?)</mark>', caseSensitive: false),
                                              builder: (context, match, style) {
                                                final Color highlightColor = isDark ? AppColors.yellow86761E : AppColors.yellowFFF9BB;
                                                final Color textColor = isDark ? AppColors.white : AppColors.grey292929;

                                                return TextSpan(
                                                  text: match.group(1),
                                                  style: style.copyWith(
                                                    backgroundColor: highlightColor,
                                                    color: textColor,
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                childCount: displayList.isEmpty ? 0 : displayList.length * 2 - 1,
                              ),
                            ),
                          // Espace en bas : nav bar + marge
                          SliverToBoxAdapter(
                            child: SizedBox(height: bottomInset + contentpadding + 30),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}