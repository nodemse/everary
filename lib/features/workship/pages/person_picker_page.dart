import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/i18n/i18n.dart';

/// Liste de l'annuaire en mode "sélection" : tap sur une personne → retourne
/// son [Person] via Navigator.pop. Utilisé pour associer un cours biblique
/// ou une visite à un contact déjà existant plutôt que d'en recréer un.
class PersonPickerPage extends StatefulWidget {
  const PersonPickerPage({super.key});

  @override
  State<PersonPickerPage> createState() => _PersonPickerPageState();
}

class _PersonPickerPageState extends State<PersonPickerPage> {
  final _repository = PredicationRepository();
  List<Map<String, dynamic>> _persons = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final persons = await _repository.getPersonsDirectory(search: _search);
    if (!mounted) return;
    setState(() {
      _persons = persons;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;
    return AppPage(
      appBar: MainAppBar(
        title: i18n().predication_choose_contact,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s12),
                child: TextField(
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: i18n().predication_search_name,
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
                  onChanged: (value) {
                    _search = value;
                    _load();
                  },
                ),
              ),
              if (_loading) const LinearProgressIndicator(),
              Expanded(
                child: _persons.isEmpty
                    ? Center(child: Padding(padding: const EdgeInsets.all(AppSpacing.s24), child: Text(i18n().predication_no_contact_found)))
                    : ListView.separated(
                        itemCount: _persons.length,
                        separatorBuilder: (context, index) => const Divider(height: 1, indent: 72),
                        itemBuilder: (context, index) {
                          final row = _persons[index];
                          final firstName = (row['FirstName'] as String?) ?? '';
                          final lastName = (row['LastName'] as String?) ?? '';
                          final congregationName = row['CongregationName'] as String?;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                              child: Text(
                                firstName.isNotEmpty ? firstName[0].toUpperCase() : '?',
                                style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text('$firstName $lastName'.trim()),
                            subtitle: congregationName != null ? Text(congregationName) : null,
                            onTap: () => Navigator.pop(context, Person.fromMap(row)),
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
