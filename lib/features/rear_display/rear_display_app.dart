import 'package:material_ui/material_ui.dart';
import 'package:everary/features/rear_display/rear_display_screen.dart';
import 'package:everary/core/ui/app_colors.dart';

/// Application Flutter dédiée à l'écran arrière mobile.
///
/// Cette app est lancée par le plugin presentation_displays dans un
/// moteur Flutter séparé quand un écran de présentation est détecté.
/// Elle utilise MaterialApp standard (pas GoRouter) car le plugin
/// attend des routes nommées.
class RearDisplayApp extends StatelessWidget {
  const RearDisplayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Everary - Écran arrière',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4A6DA7),
          surface: AppColors.black,
        ),
      ),
      // Route initiale : l'écran arrière principal
      initialRoute: 'rearDisplay',
      routes: {
        'rearDisplay': (context) => const RearDisplayScreen(),
      },
      // Fallback pour toute route non définie
      onUnknownRoute: (settings) => MaterialPageRoute(
        builder: (_) => const RearDisplayScreen(),
      ),
    );
  }
}
