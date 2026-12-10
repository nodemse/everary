import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/i18n/i18n.dart';

class AttendantsPage extends StatefulWidget {
  const AttendantsPage({super.key});

  @override
  AttendantsPageState createState() => AttendantsPageState();
}

class AttendantsPageState extends State<AttendantsPage> {
  int _count = 0;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // Demande le focus pour capter les appuis de touches
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _modifyCount(int delta) {
    HapticFeedback.mediumImpact();
    setState(() {
      _count = (_count + delta).clamp(0, 9999);
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.audioVolumeUp) {
        _modifyCount(1);
        return KeyEventResult.handled; // Empêche l'action par défaut du système
      } else if (event.logicalKey == LogicalKeyboardKey.audioVolumeDown) {
        _modifyCount(-1);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: AppPage(
        appBar: MainAppBar(title: i18n().attendants_title),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.s40),
                  Text(
                    i18n().attendants_count_label,
                    style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: AppSpacing.s10),
                  Text(
                    "$_count",
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s40),

                  _buildControlRow(1, -1),
                  const SizedBox(height: AppSpacing.s16),
                  _buildControlRow(5, -5),
                  const SizedBox(height: AppSpacing.s16),
                  _buildControlRow(10, -10),

                  const Spacer(),

                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.heavyImpact();
                      setState(() => _count = 0);
                    },
                    icon: const Icon(Icons.refresh),
                    label: Text(i18n().action_reset),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlRow(int plus, int minus) {
    return Row(
      children: [
        Expanded(
          child: _buildButton(
            label: "$minus",
            color: Colors.grey.withValues(alpha: 0.2),
            onTap: () => _modifyCount(minus),
          ),
        ),
        const SizedBox(width: AppSpacing.s16),
        Expanded(
          child: _buildButton(
            label: "+$plus",
            color: Theme.of(context).primaryColor.withValues(alpha: 0.8),
            textColor: AppColors.white,
            onTap: () => _modifyCount(plus),
          ),
        ),
      ],
    );
  }

  Widget _buildButton({required String label, required Color color, required VoidCallback onTap, Color? textColor}) {
    return SizedBox(
      height: 60,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor ?? AppColors.grey111111,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r12)),
        ),
        onPressed: onTap,
        child: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }
}