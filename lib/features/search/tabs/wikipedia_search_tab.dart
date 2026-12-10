import 'package:material_ui/material_ui.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/ui/app_colors.dart';
// Import pour lancer l'URL
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/core/api/wikipedia_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class WikipediaSearchTab extends StatefulWidget {
  final SearchPageController model;

  const WikipediaSearchTab({super.key, required this.model});

  @override
  _WikipediaSearchTabState createState() => _WikipediaSearchTabState();
}

class _WikipediaSearchTabState extends State<WikipediaSearchTab> {
  // Fonction pour lancer l'URL de l'article
  Future<void> _launchUrl(String url) async {
    // Action directe : sans connexion, le dialogue l'explique au lieu d'ouvrir une page vide
    if (!await hasInternetConnection(context: context)) return;
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  }

  @override
  Widget build(BuildContext context) {
    // Définition des couleurs pour le thème (pour un contraste lisible)
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDarkMode ? Colors.grey.shade900 : AppColors.white;
    final shadowColor = isDarkMode
        ? AppColors.black
        : Colors.grey.withValues(alpha: 0.3);

    return FutureBuilder<List<WikipediaArticle>>(
      future: widget.model.fetchWikipedia(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return getLoadingWidget(Theme.of(context).primaryColor);
        } else if (snapshot.hasError) {
          return Center(child: Text('${i18n().error_generic} : ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          // Afficher la requête de recherche si aucun résultat n'est trouvé
          final query = widget.model.query;
          return Center(
            child: Text(i18n().no_wikipedia_found(query)),
          );
        }

        final articles = snapshot.data!;

        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.s12),
          itemCount: articles.length,
          itemBuilder: (context, index) {
            final article = articles[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s16),
              // Utilisez un InkWell pour rendre le conteneur cliquable et ajouter un effet visuel
              child: InkWell(
                onTap: () {
                  if (article.url != null) {
                    _launchUrl(article.url!);
                  } else {
                    // 1. Ajoutez le message d'erreur entre guillemets.
                    // 2. Fermez l'appel de fonction avec un point-virgule.
                    showBottomMessage(
                      'Désolé, l\'URL de l\'article est manquante.',
                    );
                  }
                },
                borderRadius: BorderRadius.circular(
                  AppRadius.r10,
                ), // Assure que le splash effect respecte le border radius
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  decoration: BoxDecoration(
                    color: cardColor, // Couleur de fond du conteneur
                    borderRadius: BorderRadius.circular(AppRadius.r10),
                    border: Border.all(
                      color: isDarkMode
                          ? Colors.grey.shade800
                          : Colors.grey.shade200, // Bordure subtile
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Titre
                      Text(
                        article.title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Theme.of(context).primaryColor,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.s6),
                      // Description (Source/Catégorie)
                      Text(
                        article.description,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      // Extrait
                      Text(
                        article.extract,
                        style: const TextStyle(fontSize: 15),
                        maxLines: 8, // Limiter l'extrait à quelques lignes
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
