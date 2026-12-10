import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/widgets/home_appbar.dart';
import 'package:everary/features/home/widgets/home_content.dart';
import 'package:everary/features/home/widgets/online_section.dart';
import 'package:everary/shared/widgets/app_refresh_indicator.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  static const double _sizeDivider = 10.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      DeeplinkService().processPendingContent();
      // Icônes de la section « En ligne » décodées en avance (plus de carrés vides au scroll).
      precacheOnlineIcons(context);
    });

    // Notes et tags (page Personnel) : chargés en arrière-plan, APRÈS l'affichage de la Home,
    // pour ne pas concurrencer le chargement du texte du jour, de l'article et des sections.
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      context.read<NotesController>().loadNotes();
      context.read<TagsController>().loadTags();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: const HomeAppBar(),
      body: AppRefreshIndicator(
        onRefresh: () async {
          if (!AppDataService().isRefreshing.value) {
            await AppDataService().checkUpdatesAndRefreshContent(context);
          }
        },
        child: const HomeContent(sizeDivider: _sizeDivider),
      ),
    );
  }
}
