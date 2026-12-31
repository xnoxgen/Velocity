import 'package:flutter/material.dart';

import '../../gym/state/fit_state.dart';
import '../../gym/widgets/app_background.dart';
import '../../gym/widgets/snow.dart';

/// Shared background wrapper matching the Gym section's [AppBackground] and
/// animated [SnowLayer] for top-level non-Gym tabs without duplicating tickers.
class SectionAnimatedBackground extends StatelessWidget {
  final bool isActive;
  final Widget child;

  const SectionAnimatedBackground({
    super.key,
    required this.isActive,
    required this.child,
  });

  bool _snowing(BuildContext context) =>
      isActive &&
      !WidgetsBinding.instance.runtimeType.toString().contains('Test') &&
      fit.festive &&
      !fit.calmMotion &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
      MediaQuery.viewInsetsOf(context).bottom < 60;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: fit,
      builder: (context, _) {
        final snowing = _snowing(context);
        return Stack(
          children: [
            Positioned.fill(
              child: AppBackground(
                pattern: fit.bgPattern,
                photo: fit.bgPhotoPath,
                dim: fit.bgDim,
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: SnowLayer(
                  enabled: isActive,
                  active: snowing,
                  bar: null,
                  front: false,
                ),
              ),
            ),
            Positioned.fill(child: child),
            Positioned.fill(
              child: IgnorePointer(
                child: SnowLayer(
                  enabled: isActive,
                  active: snowing,
                  bar: null,
                  front: true,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
