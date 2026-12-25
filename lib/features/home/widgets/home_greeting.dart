import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/i18n/i18n.dart';

/// « Bonjour » ou « Bonsoir », avec le prénom quand le compte JW Hub est connecté.
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({super.key});

  @override
  Widget build(BuildContext context) {
    final int hour = DateTime.now().hour;
    final String hello = hour >= 5 && hour < 18 ? i18n().set_hello_day : i18n().set_hello_evening;
    final String name = JwHubService.instance.displayName.trim().split(' ').first;
    final double padding = AppDimensions.getContentPadding();
    return Padding(
      padding: EdgeInsets.fromLTRB(padding, AppSpacing.s16, padding, AppSpacing.s4),
      child: Text(name.isEmpty ? hello : '$hello, $name', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
    );
  }
}
