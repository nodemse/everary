import 'package:flutter/foundation.dart' show LicenseEntry, LicenseParagraph, LicenseRegistry;
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Une entrée de la liste : un paquet et toutes ses licences.
class _PackageLicenses {
  final String name;
  final List<List<LicenseParagraph>> licenses = [];
  _PackageLicenses(this.name);
}

/// Licences open source, dans le design de l'app (AppPage + MainAppBar)
/// à la place du `LicensePage` standard de Flutter.
class LicensesPage extends StatefulWidget {
  final String appName;
  final String appVersion;

  const LicensesPage({super.key, required this.appName, required this.appVersion});

  @override
  State<LicensesPage> createState() => _LicensesPageState();
}

class _LicensesPageState extends State<LicensesPage> {
  late final Future<List<_PackageLicenses>> _future = _load();
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<_PackageLicenses>> _load() async {
    final Map<String, _PackageLicenses> byPackage = {};
    await for (final LicenseEntry entry in LicenseRegistry.licenses) {
      final paragraphs = entry.paragraphs.toList();
      for (final String package in entry.packages) {
        byPackage.putIfAbsent(package, () => _PackageLicenses(package)).licenses.add(paragraphs);
      }
    }
    final list = byPackage.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color subtitleColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    return AppPage(
      appBar: MainAppBar(title: i18n().settings_open_source_licenses),
      body: FutureBuilder<List<_PackageLicenses>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return getLoadingWidget(Theme.of(context).primaryColor);

          final q = _query.trim().toLowerCase();
          final packages = q.isEmpty
              ? snapshot.data!
              : snapshot.data!.where((p) => p.name.toLowerCase().contains(q)).toList();

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: AppSpacing.s20),
            itemCount: packages.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.appName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                      const SizedBox(height: AppSpacing.s4),
                      Text(widget.appVersion, style: TextStyle(fontSize: 14, color: subtitleColor)),
                      const SizedBox(height: AppSpacing.s12),
                      TextField(
                        controller: _searchController,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          hintText: i18n().action_search,
                          isDense: true,
                        ),
                        onChanged: (value) => setState(() => _query = value),
                      ),
                    ],
                  ),
                );
              }

              final package = packages[index - 1];
              final int count = package.licenses.length;
              return Material(
                color: Colors.transparent,
                child: ListTile(
                  title: Text(package.name),
                  subtitle: Text('$count', style: TextStyle(color: subtitleColor)),
                  onTap: () => showPage(_LicenseDetailPage(package: package)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LicenseDetailPage extends StatelessWidget {
  final _PackageLicenses package;

  const _LicenseDetailPage({required this.package});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color dividerColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    return AppPage(
      appBar: MainAppBar(title: package.name),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          for (int i = 0; i < package.licenses.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
                child: Divider(color: dividerColor),
              ),
            for (final paragraph in package.licenses[i])
              Padding(
                padding: EdgeInsets.only(
                  left: paragraph.indent > 0 ? paragraph.indent * 8.0 : 0,
                  bottom: AppSpacing.s8,
                ),
                child: paragraph.indent == LicenseParagraph.centeredIndent
                    ? Center(child: Text(paragraph.text, textAlign: TextAlign.center))
                    : SelectableText(paragraph.text),
              ),
          ],
        ],
      ),
    );
  }
}
