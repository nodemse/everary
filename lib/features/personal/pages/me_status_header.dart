import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/models/userdata/person_role.dart';
import 'package:everary/data/models/userdata/person_status.dart';
import 'package:everary/data/repositories/person_repository.dart';
import 'package:everary/features/personal/pages/edit_me_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';

class MeStatusHeader extends StatefulWidget {
  const MeStatusHeader({super.key});

  @override
  State<MeStatusHeader> createState() => MeStatusHeaderState();
}

class MeStatusHeaderState extends State<MeStatusHeader> {
  final _personRepo = PersonRepository();
  
  Person? _me;
  Map<String, dynamic>? _currentStatusRow;
  List<PersonRole> _roles = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // 1. Récupération de l'utilisateur (Me)
    final mePerson = await _personRepo.getOrCreateMePerson();
    
    // 2. Récupération du statut courant et des rôles
    final statusRow = await _personRepo.getCurrentStatusRow(mePerson.personId!);
    final rolesList = await _personRepo.getPersonRoles(mePerson.personId!);

    if (mounted) {
      setState(() {
        _me = mePerson;
        _currentStatusRow = statusRow;
        _roles = rolesList;
      });
    }
  }

  /// Formatage de la date avec intl selon la locale courante
  String _formatDate(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return i18n().profile_not_provided;
    try {
      final dt = DateTime.parse(isoDate);
      return DateFormat.yMd(getSafeLocale()).format(dt);
    } catch (_) {
      return isoDate;
    }
  }

  /// Détermine l'intitulé du rôle actif (Ancien, Assistant ministériel, etc.)
  String? _getActiveRoleTitle() {
    final now = DateTime.now().toIso8601String().split('T').first;
    for (final role in _roles) {
      final isStarted = role.startDate.compareTo(now) <= 0;
      final isNotEnded = role.endDate == null || role.endDate!.compareTo(now) >= 0;
      if (isStarted && isNotEnded) {
        return PersonRole.labelFor(role.roleType);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    // Formattage du nom/prénom ou fallback vers 'Moi' s'il n'y a pas encore d'infos
    final String fullName = '${_me?.firstName ?? ''} ${_me?.lastName ?? ''}'.trim();
    final String displayName = fullName.isEmpty ? i18n().profile_myself : fullName;
    
    final int statusType = _currentStatusRow?['StatusType'] as int? ?? 2;
    final String statusLabel = PersonStatus.labelFor(statusType);
    
    final String? roleTitle = _getActiveRoleTitle();
    // Sans date de baptême : seulement le statut (ex. « Proclamateur baptisé »)
    final bool hasBaptismDate = _me?.dateBaptism?.isNotEmpty ?? false;
    final String statusLine = hasBaptismDate
        ? '$statusLabel  •  ${i18n().profile_baptism_info(_formatDate(_me?.dateBaptism))}'
        : statusLabel;

    return InkWell(
      onTap: () async {
        // Ouvre la page/dialogue de modification de profil
        await showPage(const EditMyProfilePage());
        // Recharge les données après modification
        _loadData();
      },
      borderRadius: BorderRadius.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Row(
          children: [
            Icon(
              JwIcons.person_circle__fill,
              color: theme.primaryColor,
              size: 45,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom + Prénom (ou "Moi") (+ Rôle si présent)
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          displayName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (roleTitle != null) ...[
                        const SizedBox(width: AppSpacing.s8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6, vertical: AppSpacing.s2),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppRadius.r4),
                          ),
                          child: Text(
                            roleTitle,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  // Statut Pionnier / Proclamateur & Date de Baptême
                  Text(
                    statusLine,
                    style: TextStyle(color: greyColor, fontSize: 13),
                  ),
                ],
              ),
            ),
            Icon(
              JwIcons.chevron_right,
              color: Theme.of(context).primaryColor,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  void clearProfile() {
    setState(() {
      _me = null;
      _currentStatusRow = null;
      _roles = [];
    });
  }

  void loadProfile() {
    _loadData();
  }
}