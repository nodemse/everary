import 'package:material_ui/material_ui.dart';
import 'package:everary/app/services/system/global_key_service.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/repositories/person_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:everary/shared/dialogs/congregation_picker_dialog.dart';

class EditMyProfilePage extends StatefulWidget {
  const EditMyProfilePage({super.key});

  @override
  State<EditMyProfilePage> createState() => _EditMyProfilePageState();
}

class _EditMyProfilePageState extends State<EditMyProfilePage> {
  final _repository = PersonRepository();

  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _commentController;

  DateTime? _dateOfBirth;
  DateTime? _dateBaptism;
  Person? _mePerson;
  String? _congregationName;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _addressController = TextEditingController();
    _commentController = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final me = await _repository.getOrCreateMePerson();
    if (!mounted) return;

    // Nom de « mon assemblée » (choisie ci-dessous) : affichée par défaut sur la page Adoration
    String? congregationName;
    if (me.congregationId != null) {
      try {
        final list = await PredicationRepository().getCongregationsRaw();
        final match = list.where((c) => c['CongregationId'] == me.congregationId).toList();
        if (match.isNotEmpty) congregationName = match.first['Name'] as String?;
      } catch (_) {}
    }
    if (!mounted) return;

    setState(() {
      _congregationName = congregationName;
      _mePerson = me;
      _firstNameController.text = me.firstName;
      _lastNameController.text = me.lastName;
      _phoneController.text = me.phoneNumber ?? '';
      _emailController.text = me.email ?? '';
      _addressController.text = me.address ?? '';
      _commentController.text = me.comment ?? '';

      if (me.dateOfBirthDay != null && me.dateOfBirthDay!.isNotEmpty) {
        _dateOfBirth = DateTime.tryParse(me.dateOfBirthDay!);
      }
      if (me.dateBaptism != null && me.dateBaptism!.isNotEmpty) {
        _dateBaptism = DateTime.tryParse(me.dateBaptism!);
      }
    });
  }

  Future<void> _selectDate(BuildContext context, bool isBaptism) async {
    final initialDate = isBaptism
        ? (_dateBaptism ?? DateTime.now())
        : (_dateOfBirth ?? DateTime(2000));
    final picked = await showAppDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        if (isBaptism) {
          _dateBaptism = picked;
        } else {
          _dateOfBirth = picked;
        }
      });
      _saveProfile();
    }
  }

  Future<void> _saveProfile() async {
    final currentMe = _mePerson ?? const Person(firstName: '', lastName: '', me: true);

    final updated = currentMe.copyWith(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      phoneNumber: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
      comment: _commentController.text.trim().isEmpty ? null : _commentController.text.trim(),
      dateOfBirthDay: _dateOfBirth?.toIso8601String().split('T').first,
      dateBaptism: _dateBaptism?.toIso8601String().split('T').first,
    );

    await _repository.updateMePerson(updated);
  }

  void _onFieldChanged() {
    setState(() {}); // Met à jour l'affichage dynamique (nom/prénom sous l'avatar)[cite: 1]
    _saveProfile();  // Enregistre automatiquement à chaque modification[cite: 1]
  }

  OutlineInputBorder get _commonBorder => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.r4),
        borderSide: BorderSide(color: Colors.grey.shade400),
      );

  OutlineInputBorder get _focusedBorder => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.r4),
        borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2.0),
      );

  /// Décoration commune des champs : pas de fond rempli (le thème desktop
  /// Fluent applique sinon un fond gris `controlFill`).
  InputDecoration _fieldDecoration(String label, Widget icon) => InputDecoration(
        labelText: label,
        prefixIcon: icon,
        filled: false,
        border: _commonBorder,
        enabledBorder: _commonBorder,
        focusedBorder: _focusedBorder,
      );

  /// Champ de date : même rendu que les champs texte (hauteur constante), contrairement à
  /// un ListTile dont la taille peinte différait de la taille mesurée sur desktop.
  /// Choix de « mon assemblée » : elle est affichée par défaut sur la page Adoration (réunions).
  Future<void> _pickMyCongregation() async {
    final me = _mePerson;
    if (me == null || me.personId == null) return;
    final result = await showCongregationPickerDialog(context, initialId: me.congregationId);
    if (result == null) return; // annulé
    await PredicationRepository().updatePersonCongregation(me.personId!, result == -1 ? null : result);
    await _loadProfile();
  }

  Widget _buildCongregationField() {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.r4),
      onTap: _pickMyCongregation,
      child: InputDecorator(
        isEmpty: false,
        decoration: _fieldDecoration('Mon assemblée', const Icon(JwIcons.kingdom_hall)).copyWith(
          suffixIcon: const Icon(JwIcons.chevron_right),
        ),
        child: Text(_congregationName ?? i18n().profile_not_provided, style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }

  Widget _buildDateField({
    required String label,
    required Widget icon,
    required DateTime? date,
    required bool isBaptism,
  }) {
    final String text = date == null
        ? i18n().profile_not_provided
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.r4),
      onTap: () => _selectDate(context, isBaptism),
      child: InputDecorator(
        isEmpty: false, // le libellé reste toujours au-dessus de la valeur
        decoration: _fieldDecoration(label, icon).copyWith(
          suffixIcon: const Icon(JwIcons.calendar),
        ),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String displayName = [
      _firstNameController.text.trim(),
      _lastNameController.text.trim(),
    ].where((s) => s.isNotEmpty).join(' ');

    return AppPage(
      appBar: MainAppBar(
        title: i18n().profile_title,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: kMaxMenuItemWidth,
          ),
          // Optimisation : On isole le ValueListenableBuilder uniquement sur le padding du ListView
          child: ValueListenableBuilder<double>(
            valueListenable: GlobalKeyService.everaryAppKey.currentState!.globalFixedKeyboardHeight,
            builder: (context, keyboardHeight, child) {
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s16,
                  AppSpacing.s16,
                  AppSpacing.s16 + keyboardHeight,
                ),
                children: [
                  // --- Section En-tête ---[cite: 1]
                  Center(
                    child: Column(
                      children: [
                        Icon(
                          JwIcons.person_circle__fill,
                          size: 90,
                          color: Theme.of(context).primaryColor,
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          displayName.isNotEmpty ? displayName : i18n().profile_myself,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (displayName.isEmpty)
                          Text(
                            i18n().profile_prompt,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  const Divider(),
                  const SizedBox(height: AppSpacing.s12),
              
                  // --- Prénom ---[cite: 1]
                  TextFormField(
                    controller: _firstNameController,
                    decoration: _fieldDecoration(
                      i18n().forebears_type_firstname,
                      Icon(JwIcons.brother),
                    ),
                    onChanged: (_) => _onFieldChanged(),
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  // --- Nom ---[cite: 1]
                  TextFormField(
                    controller: _lastNameController,
                    decoration: _fieldDecoration(
                      i18n().people_last_name,
                      Icon(JwIcons.brother),
                    ),
                    onChanged: (_) => _onFieldChanged(),
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  // --- Date de baptême ---
                  _buildDateField(
                    label: i18n().profile_baptism_date,
                    icon: const Icon(JwIcons.baptism),
                    date: _dateBaptism,
                    isBaptism: true,
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  // --- Date de naissance ---
                  _buildDateField(
                    label: i18n().profile_birth_date,
                    icon: const Icon(JwIcons.calendar),
                    date: _dateOfBirth,
                    isBaptism: false,
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  // --- Mon assemblée (affichée par défaut sur la page Adoration) ---
                  _buildCongregationField(),
                  const SizedBox(height: AppSpacing.s12),

                  // --- Téléphone ---
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: _fieldDecoration(
                      i18n().people_phone,
                      const Icon(Icons.phone_outlined),
                    ),
                    onChanged: (_) => _onFieldChanged(),
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  // --- Email ---
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _fieldDecoration(
                      i18n().profile_email,
                      Icon(JwIcons.envelope),
                    ),
                    onChanged: (_) => _onFieldChanged(),
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  // --- Adresse ---
                  TextFormField(
                    controller: _addressController,
                    decoration: _fieldDecoration(
                      i18n().profile_address,
                      Icon(JwIcons.home),
                    ),
                    onChanged: (_) => _onFieldChanged(),
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  // --- Notes ---
                  TextFormField(
                    controller: _commentController,
                    maxLines: 3,
                    decoration: _fieldDecoration(
                      i18n().profile_notes,
                      Icon(JwIcons.document_form_pen),
                    ),
                    onChanged: (_) => _onFieldChanged(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}