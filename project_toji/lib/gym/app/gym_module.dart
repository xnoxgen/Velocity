import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart';
import '../theme/app_theme.dart';
import '../widgets/keyboard_guard.dart';
import 'app_shell.dart';

class GymModule extends StatefulWidget {
  const GymModule({super.key, this.isActive = true});

  final bool isActive;

  static const double maxTextScale = 1.15;

  @override
  State<GymModule> createState() => _GymModuleState();
}

class _GymModuleState extends State<GymModule> {
  var _look = (
    fit.themeMode,
    fit.locale,
    fit.themePref == 'amoled',
    fit.textSize,
    fit.calmMotion,
  );

  @override
  void initState() {
    super.initState();
    fit.addListener(_watch);
  }

  @override
  void dispose() {
    fit.removeListener(_watch);
    super.dispose();
  }

  void _watch() {
    final look = (
      fit.themeMode,
      fit.locale,
      fit.themePref == 'amoled',
      fit.textSize,
      fit.calmMotion,
    );
    if (look != _look && mounted) {
      setState(() => _look = look);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final system =
        media.textScaler
            .clamp(maxScaleFactor: GymModule.maxTextScale)
            .scale(100) /
        100;

    final ThemeData gymTheme;
    if (fit.themePref == 'light') {
      gymTheme = AppTheme.light;
    } else if (_look.$3) {
      gymTheme = AppTheme.amoled;
    } else {
      gymTheme = AppTheme.dark;
    }

    return Theme(
      data: gymTheme,
      child: Localizations.override(
        context: context,
        locale: _look.$2,
        delegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        child: MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(system * fit.textFactor),
            disableAnimations: media.disableAnimations || fit.calmMotion,
          ),
          child: KeyboardGuard(child: AppShell(isActive: widget.isActive)),
        ),
      ),
    );
  }
}
