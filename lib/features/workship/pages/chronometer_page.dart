import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/congregation/chronometer_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/i18n/i18n.dart';

class ChronometerPage extends StatefulWidget {
  const ChronometerPage({super.key});

  @override
  ChronometerPageState createState() => ChronometerPageState();
}

class ChronometerPageState extends State<ChronometerPage> {
  final ChronometerService _service = ChronometerService();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRunning = _service.stopwatch.isRunning;

    return AppPage(
      appBar: MainAppBar(
        title: i18n().action_chronometer,
      ),
      body: Column(
        children: [
          const SizedBox(height: AppSpacing.s40),

          // Temps principal
          ValueListenableBuilder<String>(
            valueListenable: _service.formattedTimeFull,
            builder: (context, timeText, _) {
              return Text(
                timeText, // Affiche "00:00:00.00"
                style: theme.textTheme.displayMedium?.copyWith(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              );
            },
          ),

          const SizedBox(height: AppSpacing.s40),

          // Liste des tours
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: theme.dividerColor)),
              ),
              child: ListView.separated(
                controller: _scrollController,
                itemCount: _service.laps.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: theme.dividerColor),
                itemBuilder: (context, index) {
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                    leading: Text(
                      i18n().chronometer_lap((index + 1).toString()),
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
                    ),
                    trailing: Text(
                      _service.laps[index],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Boutons
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Row(
              children: [
                Expanded(
                  child: _buildButton(
                    onPressed: () {
                      setState(() {
                        if (isRunning) {
                          _service.addLap();
                        } else {
                          _service.reset();
                        }
                      });
                    },
                    label: isRunning ? i18n().chronometer_lap_button : i18n().action_reset,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    foregroundColor: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: _buildButton(
                    onPressed: () {
                      setState(() {
                        _service.startStop();
                      });
                    },
                    label: isRunning ? i18n().action_pause : i18n().chronometer_start,
                    // Démarrer = style principal du thème ; Pause = couleurs "error" du thème
                    backgroundColor: isRunning ? theme.colorScheme.errorContainer : null,
                    foregroundColor: isRunning ? theme.colorScheme.onErrorContainer : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButton({
    required VoidCallback onPressed,
    required String label,
    Color? backgroundColor,
    Color? foregroundColor,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s16),
        elevation: 0,
        minimumSize: Size.zero,
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }
}