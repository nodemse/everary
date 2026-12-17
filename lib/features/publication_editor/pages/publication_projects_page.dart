import 'package:jwpub_builder/jwpub_builder.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/features/publication_editor/models/editor_project.dart';
import 'package:everary/features/publication_editor/pages/publication_editor_page.dart';
import 'package:everary/features/publication_editor/pages/publication_meta_dialog.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Liste des publications en cours de création (point d'entrée : Réglages > Créer une publication).
class PublicationProjectsPage extends StatefulWidget {
  const PublicationProjectsPage({super.key});

  @override
  State<PublicationProjectsPage> createState() => _PublicationProjectsPageState();
}

class _PublicationProjectsPageState extends State<PublicationProjectsPage> {
  late Future<List<EditorProject>> _future;

  @override
  void initState() {
    super.initState();
    _future = EditorProject.loadAll();
  }

  void _reload() => setState(() => _future = EditorProject.loadAll());

  Future<void> _create() async {
    final meta = await showPublicationMetaDialog(context, PublicationMeta(title: 'Ma publication', symbol: 'mpub'), isNew: true);
    if (meta == null) return;
    final project = await EditorProject.create(meta);
    if (!mounted) return;
    await showPage(PublicationEditorPage(project: project));
    _reload();
  }

  Future<void> _delete(EditorProject p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer ce projet ?'),
        content: Text('« ${p.meta.title} » et ses images seront supprimés de cet appareil.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) {
      await p.delete();
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: AppBar(title: const Text('Créer une publication')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: const Text('Nouvelle publication')),
      body: FutureBuilder<List<EditorProject>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final projects = snap.data!;
          if (projects.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Aucune publication en cours.\nAppuyez sur « Nouvelle publication » pour écrire la vôtre, puis générez un fichier .jwpub.', textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: projects.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final p = projects[i];
              return ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(p.meta.title),
                subtitle: Text('${p.meta.jwpubName} · ${p.docs.length} document(s)'),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(p)),
                onTap: () async {
                  await showPage(PublicationEditorPage(project: p));
                  _reload();
                },
              );
            },
          );
        },
      ),
    );
  }
}
