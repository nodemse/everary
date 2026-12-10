import 'package:material_ui/material_ui.dart';
import 'package:flutter_contacts/flutter_contacts.dart' show Contact;

import 'package:everary/app/services/congregation/contact_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Liste interne avec cases à cocher pour importer plusieurs contacts du
/// téléphone d'un coup dans l'annuaire (Person). Retourne la liste des
/// contacts cochés (avec displayName + téléphone), ou une liste vide si
/// annulé.
///
/// Peut aussi être utilisée en mode [singleSelection] : dans ce cas, un
/// simple tap sur un contact referme directement la page avec ce contact
/// (liste à 1 élément), ce qui permet de la réutiliser comme "recherche +
/// ajout rapide" depuis n'importe quel dialog de sélection de personnes.
class ContactMultiPickerPage extends StatefulWidget {
  /// Si vrai, tapper un contact le sélectionne immédiatement (pas de FAB,
  /// pas de cases à cocher).
  final bool singleSelection;

  /// Texte de recherche pré-rempli (ex: ce que l'utilisateur avait déjà
  /// tapé dans le champ de recherche du dialog appelant).
  final String? initialQuery;

  /// Identifiants de contacts déjà importés dans l'annuaire : ils sont
  /// masqués de la liste pour éviter les doublons.
  final Set<String> excludeContactIds;

  const ContactMultiPickerPage({
    super.key,
    this.singleSelection = false,
    this.initialQuery,
    this.excludeContactIds = const {},
  });

  @override
  State<ContactMultiPickerPage> createState() => _ContactMultiPickerPageState();
}

class _ContactMultiPickerPageState extends State<ContactMultiPickerPage> {
  List<Contact> _contacts = [];
  List<Contact> _filtered = [];
  final Set<String> _selectedIds = {};
  late final TextEditingController _searchController;
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _search = widget.initialQuery ?? '';
    _searchController = TextEditingController(text: _search);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final contacts = await ContactService.getAllContactsWithPhones();
    if (!mounted) return;
    setState(() {
      _contacts = contacts
          .where((c) => c.phones.isNotEmpty)
          .where((c) => !widget.excludeContactIds.contains(c.id))
          .toList();
      _loading = false;
      _applySearch(_search);
    });
  }

  void _applySearch(String value) {
    setState(() {
      _search = value;
      _filtered = _search.isEmpty
          ? _contacts
          : _contacts.where((c) => (c.displayName ?? '').toLowerCase().contains(_search.toLowerCase())).toList();
    });
  }

  void _confirm() {
    final selected = _contacts.where((c) => _selectedIds.contains(c.id)).toList();
    Navigator.pop(context, selected);
  }

  void _selectSingle(Contact contact) {
    Navigator.pop(context, [contact]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    return AppPage(
      appBar: MainAppBar(
        title: widget.singleSelection ? i18n().people_search_contact : i18n().people_import_contacts,
      ),
      floatingActionButton: !widget.singleSelection && _selectedIds.isNotEmpty
      ? FloatingActionButton.extended(
          onPressed: _confirm,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.r16)),
          ),
          label: Text(
            'IMPORTER (${_selectedIds.length})',
            style: const TextStyle(color: AppColors.white),
          ),
        )
      : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
          child: _loading
              ? getLoadingWidget(Theme.of(context).primaryColor)
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.s12),
                      child: TextField(
                        controller: _searchController,
                        autofocus: widget.singleSelection,
                        keyboardType: TextInputType.text,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: i18n().search_bar_search,
                          hintStyle: TextStyle(color: greyColor),
                          prefixIcon: Icon(JwIcons.magnifying_glass, color: greyColor),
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
                        cursorColor: theme.primaryColor,
                        onChanged: _applySearch,
                      ),
                    ),
                    if (_contacts.isEmpty)
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.s24),
                            child: Text(
                              "Aucun contact avec un numéro de téléphone trouvé, ou l'accès aux contacts a été refusé.",
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      )
                    else if (_filtered.isEmpty)
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.s24),
                            child: Text(
                              i18n().people_no_contact_matches,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.builder(
                          itemCount: _filtered.length,
                          itemBuilder: (context, index) {
                            final contact = _filtered[index];
                            final phone = ContactService.primaryPhone(contact) ?? '';

                            if (widget.singleSelection) {
                              return ListTile(
                                leading: const Icon(JwIcons.person_plus),
                                title: Text(contact.displayName ?? ''),
                                subtitle: Text(phone),
                                onTap: () => _selectSingle(contact),
                              );
                            }

                            final selected = _selectedIds.contains(contact.id);
                            return CheckboxListTile(
                              value: selected,
                              activeColor: Theme.of(context).primaryColor,
                              onChanged: (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _selectedIds.add(contact.id ?? '');
                                  } else {
                                    _selectedIds.remove(contact.id);
                                  }
                                });
                              },
                              title: Text(contact.displayName ?? ''),
                              subtitle: Text(phone),
                            );
                          },
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
