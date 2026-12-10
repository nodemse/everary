import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/constants/assets.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/features/settings/pages/debug_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _showDebugButton = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 10), () {
      if (mounted) {
        setState(() {
          _showDebugButton = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = AppColors.blue143368;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color? progressBackgroundColor = isDark ? Colors.grey[600] : Colors.grey[200];
    final double iconSize = isDesktop() ? 220 : 130;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: iconSize * 0.8,
                  height: iconSize * 0.8,
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.all(Radius.circular(AppRadius.r8)),
                  ),
                ),
                SizedBox(
                  width: iconSize,
                  height: iconSize,
                  child: Image.asset(
                    Assets.assetsIconsEveraryFull,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            SizedBox(
              height: 3,
              width: iconSize,
              child: LinearProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                backgroundColor: progressBackgroundColor,
              ),
            ),
            if (_showDebugButton) ...[
              const SizedBox(height: AppSpacing.s20),
              ElevatedButton.icon(
                onPressed: () {
                  showPage(const DebugPage());
                },
                icon: const Icon(Icons.bug_report),
                label: const Text('Bouton Debug'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: AppColors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
