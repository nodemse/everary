import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:countries_world_map/countries_world_map.dart';
import 'package:countries_world_map/data/maps/world_map.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:html/parser.dart' show parse;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/features/search/models/suggestion.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Modèle pour les données du tableau des pays avec support du genre
class ForebearsCountry {
  final String name;
  final String code;
  final String incidence;
  final String frequency;
  final String rank;
  final String? malePct;
  final String? femalePct;

  ForebearsCountry({
    required this.name,
    required this.code,
    required this.incidence,
    required this.frequency,
    required this.rank,
    this.malePct,
    this.femalePct,
  });
}

class ForebearsPage extends StatefulWidget {
  const ForebearsPage({super.key});

  @override
  State<ForebearsPage> createState() => _ForebearsPageState();
}

class _ForebearsPageState extends State<ForebearsPage> {
  List<ForebearsCountry> _countries = [];
  Map<String, String>? _selectedDetails;
  bool _isLoadingDetails = false;
  bool _isMapBeingTouched = false;
  final TransformationController _mapController = TransformationController();
  bool _mapZoomed = false;

  final ValueNotifier<List<SuggestionItem>> suggestionsNotifier = ValueNotifier([]);

  Future<void> _fetchForebearsSuggestions(String query) async {
    if (query.trim().isEmpty) return;
    if (!await hasInternetConnection()) return;

    try {
      final url = ApiService.buildForebearsUri(query);
      final response = await JwApi.httpGetUri(url);

      if (response.statusCode == 200) {
        // 2. On vérifie et on décode si c'est une String, sinon on prend response.data tel quel
        final rawData = response.data;
        final List<dynamic> jsonList = rawData is String 
            ? jsonDecode(rawData) as List<dynamic> 
            : rawData as List<dynamic>;

        // 3. Ta transformation élégante reste inchangée
        final List<SuggestionItem> newSuggestions = jsonList.map((result) {
          final String type = result['type'] ?? '';
          final String name = result['name'] ?? '';

          return SuggestionItem(
            type: type,
            query: name,
            title: name,
            icon: type == 's' ? JwIcons.family : JwIcons.brother,
          );
        }).toList();

        suggestionsNotifier.value = newSuggestions;
      }
    } 
    catch (e) {
      AppLogger.logger.e('Erreur suggestions Forebears', error: e);
    }
  }

  Future<String> _getFullUrl(String path) async {
    final language = EverarySettings().libraryLanguage.value;
    final lang = language.primaryIetfCode ?? language.isoAlpha2Code ?? 'en';

    // On délègue la construction complexe à ApiService
    return ApiService.buildForebearsPageUri(
      path: path, 
      lang: lang
    ).toString();
  }

  Future<void> _fetchDetails(String path) async {
    if (!await hasInternetConnection(context: context) || !mounted) return;
    setState(() {
      _isLoadingDetails = true;
      _selectedDetails = null;
      _countries = [];
    });

    try {
      final fullUrl = await _getFullUrl(path);
      ensureNetworkAllowed(); // mode hors ligne
      final response = await http.get(Uri.parse(fullUrl));

      if (response.statusCode == 200) {
        var document = parse(response.body);
        var contentBox = document.querySelector('.content-box-content.medium-text.tablet-slim');

        if (contentBox != null) {
          String count = contentBox.querySelector('.accent b')?.text ?? i18n().forebears_unknown;
          var stats = contentBox.querySelectorAll('.statistic-single');

          String prevalent = "N/A", prevalentCode = "";
          String density = "N/A", densityCode = "";

          if (stats.isNotEmpty) {
            var detail = stats[0].querySelector('.detail');
            prevalent = detail?.text.trim() ?? "N/A";
            prevalentCode = detail?.querySelector('use')?.attributes['href']?.split('#').last ?? "";
          }
          if (stats.length > 1) {
            var detail = stats[1].querySelector('.detail');
            density = detail?.text.trim() ?? "N/A";
            densityCode = detail?.querySelector('use')?.attributes['href']?.split('#').last ?? "";
          }

          List<ForebearsCountry> tempCountries = [];
          var rows = document.querySelectorAll('.nation-table tbody tr');

          for (var row in rows) {
            var cols = row.querySelectorAll('td');
            if (cols.length >= 4) {
              bool hasGender = cols.length == 5;
              
              // Extraction des genres (mâle / femelle)
              String? male, female;
              var genderCell = hasGender ? cols[1] : null;
              if (genderCell != null) {
                male = genderCell.querySelector('.m')?.text.trim();
                female = genderCell.querySelector('.f')?.text.trim();
              }

              tempCountries.add(ForebearsCountry(
                name: cols[0].text.trim(),
                code: cols[0].querySelector('use')?.attributes['href']?.split('#').last ?? "",
                incidence: hasGender ? cols[2].text.trim() : cols[1].text.trim(),
                frequency: hasGender ? cols[3].text.trim() : cols[2].text.trim(),
                rank: hasGender ? cols[4].text.trim() : cols[3].text.trim(),
                malePct: male,
                femalePct: female,
              ));
            }
          }

          setState(() {
            _countries = tempCountries;
            _selectedDetails = {
              'count': count,
              'prevalent': prevalent,
              'prevalentCode': prevalentCode,
              'density': density,
              'densityCode': densityCode,
              'name': capitalize(fullUrl.split('/').last),
              'url': fullUrl
            };
          });
        }
      }
    } 
    catch (e) {
      AppLogger.logger.e('Scraping error', error: e);
    } 
    finally {
      setState(() => _isLoadingDetails = false);
    }
  }

  /// Formate "1:33,211" en "1 sur 33 211" et gère les virgules
  String _formatFrequency(String raw) {
    final parts = raw.split(':');
    if (parts.length != 2) return _formatNumber(raw);
    return i18n().forebears_frequency_format(_formatNumber(parts[0]), _formatNumber(parts[1]));
  }
  String _formatNumber(String raw) => raw.replaceAll(',', ' ');

  /// Zoom de la carte par les boutons + / - / recentrer (mobile comme Windows).
  void _zoomMap(double factor) {
    final Matrix4 m = _mapController.value.clone();
    final double current = m.getMaxScaleOnAxis();
    final double target = (current * factor).clamp(1.0, 75.0);
    final double k = target / current;
    // Zoom centré sur le milieu visible de la carte (taille approximative : largeur de la carte, hauteur = largeur / 2)
    final Size size = context.size ?? const Size(300, 150);
    final Offset c = Offset(size.width / 2, size.width / 4);
    m.translateByDouble(c.dx, c.dy, 0, 1);
    m.scaleByDouble(k, k, 1, 1);
    m.translateByDouble(-c.dx, -c.dy, 0, 1);
    _mapController.value = target <= 1.0 ? Matrix4.identity() : m;
  }

  Widget _mapButton(IconData icon, VoidCallback onTap, bool isDark) {
    return Material(
      color: isDark ? AppColors.grey333333 : AppColors.white,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 34, height: 34, child: Icon(icon, size: 20, color: isDark ? AppColors.white : AppColors.grey292929)),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _mapController.addListener(() {
      final bool zoomed = _mapController.value.getMaxScaleOnAxis() > 1.02;
      if (zoomed != _mapZoomed && mounted) setState(() => _mapZoomed = zoomed);
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Map<String, Color> _generateMapColors() {
    Map<String, Color> mapColors = {};
    if (_countries.isEmpty) return mapColors;

    final List<Color> paliersCouleurs = [
      AppColors.yellowF8D587,
      AppColors.orangeF2B05E,
      AppColors.orangeE88B3A,
      AppColors.orangeD85D2A,
      AppColors.redB41D21,
    ];

    List<double> ranks = _countries
        .map((c) => double.tryParse(c.rank.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0)
        .where((r) => r > 0).toList();

    if (ranks.isEmpty) return mapColors;
    ranks.sort();
    double minRank = ranks.first;
    double maxRank = ranks.last;

    for (var country in _countries) {
      if (country.code.isNotEmpty) {
        double currentRank = double.tryParse(country.rank.replaceAll(RegExp(r'[^0-9]'), '')) ?? maxRank;
        double ratio = 1.0;
        if (maxRank != minRank) ratio = 1.0 - ((currentRank - minRank) / (maxRank - minRank));
        int indexPalier = (ratio * (paliersCouleurs.length - 1)).round().clamp(0, paliersCouleurs.length - 1);
        mapColors[country.code.toLowerCase()] = paliersCouleurs[indexPalier];
      }
    }
    return mapColors;
  }
  

  @override
  Widget build(BuildContext context) {
    final double contentpadding = AppDimensions.getContentPadding();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    
    return AppPage(
      appBar: AppSearchBar(
        onSearchTextChanged: (query) async {
          await _fetchForebearsSuggestions(query);
        },
        onSuggestionTap: (item) {
          _fetchDetails('surnames/${item.item!.query.trim().toLowerCase()}');
        },
        onSubmit: (query) {
          _fetchDetails('surnames/${query.trim().toLowerCase()}');
        },
        onReset: () {
          setState(() {
            _countries = [];
            _selectedDetails = null;
          });
        },
        suggestionsNotifier: suggestionsNotifier,
        openOnCreate: true,
      ),
      body: Stack(
        children: [
          if(!_isLoadingDetails)
            _selectedDetails == null ? emptyStateWidget(i18n().forebears_empty_state_text, JwIcons.globe_lands) 
            : SingleChildScrollView(
                padding: EdgeInsets.all(contentpadding),
                physics: _isMapBeingTouched ? const NeverScrollableScrollPhysics() : const ScrollPhysics(),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: kMaxMenuItemWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_selectedDetails!['name']!, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: titleColor)),
                        const SizedBox(height: AppSpacing.s10),
                        Text(i18n().forebears_count_description(_selectedDetails!['count']!), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? AppColors.white : AppColors.grey292929)),
                        const Divider(height: 30),
                        Row(children: [
                          Expanded(child: _buildStatRow(i18n().forebears_prevalent_label, _selectedDetails!['prevalent']!, _selectedDetails!['prevalentCode'])),
                          Expanded(child: _buildStatRow(i18n().forebears_density_label, _selectedDetails!['density']!, _selectedDetails!['densityCode'])),
                        ]),
                        const SizedBox(height: AppSpacing.s30),
                        Text(i18n().forebears_map_title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: titleColor)),
                        const SizedBox(height: AppSpacing.s12),
                        Listener(
                          onPointerSignal: (pointerSignal) {
                            if (pointerSignal is PointerScrollEvent) {
                              // Si c'est un scroll, on "consomme" l'événement
                              // Cela empêche le parent (SingleChildScrollView) de le recevoir
                              setState(() => _isMapBeingTouched = true);
                            }
                          },
                          child: MouseRegion(
                            onExit: (_) => setState(() => _isMapBeingTouched = false),
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.grey121212 : AppColors.greyF1F1F1,
                                borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                                border: Border.all(color: isDark ? AppColors.white : AppColors.grey282828),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                                child: Stack(children: [
                                InteractiveViewer(
                                  transformationController: _mapController,
                                  // Un doigt fait défiler la page tant que la carte n'est pas zoomée ; deux doigts (ou les boutons +/-) zooment
                                  panEnabled: _mapZoomed,
                                  onInteractionStart: (_) => setState(() => _isMapBeingTouched = true),
                                  onInteractionEnd: (_) => setState(() => _isMapBeingTouched = false),
                                  minScale: 1.0,
                                  maxScale: 75.0,
                                  child: SimpleMap(
                                    instructions: SMapWorld.instructions,
                                    colors: _generateMapColors(),
                                    countryBorder: CountryBorder(color: isDark ? AppColors.grey5B5B5B : AppColors.greyC0C0C0, width: 0.3),
                                    defaultColor: isDark ? AppColors.grey292929 : AppColors.greyC0C0C0,
                                    callback: (id, name, _) => _showCountryDialog(id, name),
                                  ),
                                ),
                                PositionedDirectional(
                                  end: 8,
                                  bottom: 8,
                                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                                    _mapButton(Icons.add, () => _zoomMap(2), isDark),
                                    const SizedBox(height: 6),
                                    _mapButton(Icons.remove, () => _zoomMap(0.5), isDark),
                                    if (_mapZoomed) ...[
                                      const SizedBox(height: 6),
                                      _mapButton(Icons.fit_screen, () => _mapController.value = Matrix4.identity(), isDark),
                                    ],
                                  ]),
                                ),
                                ]),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s32),
                        Text(i18n().forebears_table_title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: titleColor)),
                        const SizedBox(height: AppSpacing.s12),
                        if (_countries.isNotEmpty) _buildCountryTable(isDark),
                        const SizedBox(height: 25),
                        TextButton(
                          onPressed: () => launchUrl(Uri.parse(_selectedDetails!['url']!)),
                          style: TextButton.styleFrom(foregroundColor: AppColors.white, backgroundColor: titleColor, minimumSize: const Size(double.infinity, 45), shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero)),
                          child: Text(i18n().forebears_external_link, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          if (_isLoadingDetails) getLoadingWidget(Theme.of(context).primaryColor),
        ],
      ),
    );
  }

  void _showCountryDialog(String id, String name) {
    ForebearsCountry? country = _countries.firstWhereOrNull((c) => c.code == id);
    if (country == null) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    showAppDialog(
      context: context,
      useHorizontalPadding: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drapeau et libellé alignés proprement
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.r2),
                child: Image.network(
                  ApiService.getFlagUrl(country.code),
                  width: 30, // Un peu plus grand pour la lisibilité
                  errorBuilder: (_, _, _) => const Icon(Icons.flag, size: 30),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Text(
                country.name,
                style: TextStyle(fontSize: 16, color: isDark ? AppColors.white : AppColors.black, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.s8),
            child: Divider(),
          ),
          _buildRichInfo(i18n().forebears_incidence_label, _formatNumber(country.incidence)),
          const SizedBox(height: AppSpacing.s10),
          _buildRichInfo(i18n().forebears_frequency_label, _formatFrequency(country.frequency)),
          const SizedBox(height: AppSpacing.s10),
          _buildRichInfo(i18n().forebears_rank_label, _formatNumber(country.rank)),
          
          if (country.malePct != null || country.femalePct != null) ...[
            const SizedBox(height: AppSpacing.s20),
            Text(i18n().forebears_gender_stats_title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: AppSpacing.s8),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r6),
              child: Row(children: [
                if (country.malePct != null) 
                  Expanded(
                    flex: int.tryParse(country.malePct!.replaceAll('%', '')) ?? 0, 
                    child: Container(height: 24, color: Colors.blue[400], child: Center(child: Text("♂ ${country.malePct}", style: const TextStyle(color: AppColors.white, fontSize: 11, fontWeight: FontWeight.bold))))
                  ),
                if (country.femalePct != null) 
                  Expanded(
                    flex: int.tryParse(country.femalePct!.replaceAll('%', '')) ?? 0, 
                    child: Container(height: 24, color: Colors.pink[300], child: Center(child: Text("♀ ${country.femalePct}", style: const TextStyle(color: AppColors.white, fontSize: 11, fontWeight: FontWeight.bold))))
                  ),
              ]),
            ),
          ]
        ],
      ),
      buttons: [AppDialogButton(label: i18n().action_ok, closeDialog: true)],
      buttonAxisAlignment: MainAxisAlignment.end
    );
  }

  Widget _buildRichInfo(String label, String value) {
    return Text.rich(TextSpan(children: [
      TextSpan(text: label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      TextSpan(text: ' '),
      TextSpan(text: value, style: const TextStyle(fontSize: 16)),
    ]));
  }

  Widget _buildCountryTable(bool isDark) {
    final Color border = isDark ? AppColors.grey333333 : AppColors.greyC0C0C0;
    final Color textColor = isDark ? AppColors.white : AppColors.grey292929;
    final Color headerBg = isDark ? AppColors.grey292929 : AppColors.greyF1F1F1;
    TextStyle head() => TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textColor);
    return Container(
      decoration: BoxDecoration(border: Border.all(color: border), borderRadius: BorderRadius.circular(AppRadius.r4)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.r4),
        child: Table(
        columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(2), 2: FlexColumnWidth(1.5)},
        children: [
          TableRow(decoration: BoxDecoration(color: headerBg), children: [
            Padding(padding: const EdgeInsets.all(AppSpacing.s10), child: Text(i18n().forebears_table_header_place, style: head())),
            Padding(padding: const EdgeInsets.all(AppSpacing.s10), child: Text(i18n().forebears_table_header_incidence, style: head())),
            Padding(padding: const EdgeInsets.all(AppSpacing.s10), child: Text(i18n().forebears_table_header_rank, style: head())),
          ]),
          ..._countries.map((c) => TableRow(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: border))),
            children: [
              Padding(padding: const EdgeInsets.all(AppSpacing.s10), child: Row(children: [
                if (c.code.isNotEmpty) Padding(padding: const EdgeInsets.only(right: AppSpacing.s8), child: Image.network(ApiService.getFlagUrl(c.code, width: 20), width: 20)),
                Expanded(child: Text(c.name, style: TextStyle(fontSize: 13, color: textColor), overflow: TextOverflow.ellipsis)),
              ])),
              Padding(padding: const EdgeInsets.all(AppSpacing.s10), child: Text(_formatNumber(c.incidence), style: TextStyle(fontSize: 13, color: textColor))),
              Padding(padding: const EdgeInsets.all(AppSpacing.s10), child: Text(_formatNumber(c.rank), style: TextStyle(fontSize: 13, color: textColor))),
            ],
          )),
        ],
      ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value, String? code) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      const SizedBox(height: AppSpacing.s4),
      Row(children: [
        if (code != null && code.isNotEmpty) Padding(padding: const EdgeInsets.only(right: AppSpacing.s6), child: Image.network(ApiService.getFlagUrl(code, width: 20), width: 20, errorBuilder: (_, _, _) => const SizedBox())),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
      ]),
    ]);
  }
}