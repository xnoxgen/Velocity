import 'package:flutter/material.dart';

@immutable
class GymColors extends ThemeExtension<GymColors> {
  const GymColors({
    required this.pageBg,
    required this.bg,
    required this.bgRaised,
    required this.bgRaised2,
    required this.border,
    required this.navBg,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.ember,
    required this.emberDeep,
    required this.onEmber,
    required this.emberSoft,
    required this.emberShadow,
    required this.accent,
    required this.accentSoft,
    required this.brass,
    required this.sage,
    required this.sageSoft,
    required this.mutedFill,
    required this.heatEmpty,
    required this.info,
    required this.warn,
    required this.danger,
  });

  final Color pageBg;
  final Color bg;
  final Color bgRaised;
  final Color bgRaised2;
  final Color border;
  final Color navBg;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;
  final Color ember;
  final Color emberDeep;
  final Color onEmber;
  final Color emberSoft;
  final Color emberShadow;
  final Color accent;
  final Color accentSoft;
  final Color brass;
  final Color sage;
  final Color sageSoft;
  final Color mutedFill;
  final Color heatEmpty;
  final Color info;
  final Color warn;
  final Color danger;

  static const dark = GymColors(
    pageBg: Color(0xFF090909),
    bg: Color(0xFF090909),
    bgRaised: Color(0xFF191919),
    bgRaised2: Color(0xFF222222),
    border: Color(0xFF303030),
    navBg: Color(0xEB121212),
    text: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFA8A8A8),
    textTertiary: Color(0xFF737373),
    ember: Color(0xFFD4AF37),
    emberDeep: Color(0xFF9C791D),
    onEmber: Color(0xFF090909),
    emberSoft: Color(0x26D4AF37),
    emberShadow: Color(0x80000000),
    accent: Color(0xFFD4AF37),
    accentSoft: Color(0x26D4AF37),
    brass: Color(0xFFF5D76E),
    sage: Color(0xFF65C98B),
    sageSoft: Color(0x2665C98B),
    mutedFill: Color(0xFF222222),
    heatEmpty: Color(0xFF121212),
    info: Color(0xFF7FA8C9),
    warn: Color(0xFFF5D76E),
    danger: Color(0xFFE57373),
  );

  static const amoled = GymColors(
    pageBg: Color(0xFF090909),
    bg: Color(0xFF090909),
    bgRaised: Color(0xFF121212),
    bgRaised2: Color(0xFF191919),
    border: Color(0xFF303030),
    navBg: Color(0xEB090909),
    text: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFA8A8A8),
    textTertiary: Color(0xFF737373),
    ember: Color(0xFFD4AF37),
    emberDeep: Color(0xFF9C791D),
    onEmber: Color(0xFF090909),
    emberSoft: Color(0x26D4AF37),
    emberShadow: Color(0x80000000),
    accent: Color(0xFFD4AF37),
    accentSoft: Color(0x26D4AF37),
    brass: Color(0xFFF5D76E),
    sage: Color(0xFF65C98B),
    sageSoft: Color(0x2665C98B),
    mutedFill: Color(0xFF191919),
    heatEmpty: Color(0xFF121212),
    info: Color(0xFF7FA8C9),
    warn: Color(0xFFF5D76E),
    danger: Color(0xFFE57373),
  );

  static const light = GymColors(
    pageBg: Color(0xFFFAF8F3),
    bg: Color(0xFFF5F1E6),
    bgRaised: Color(0xFFFFFFFF),
    bgRaised2: Color(0xFFECE6D6),
    border: Color(0xFFDCD3BC),
    navBg: Color(0xF2FAF8F3),
    text: Color(0xFF14110A),
    textSecondary: Color(0xFF5D5340),
    textTertiary: Color(0xFF8A7E65),
    ember: Color(0xFF9C791D),
    emberDeep: Color(0xFF755A12),
    onEmber: Color(0xFFFFFFFF),
    emberSoft: Color(0x219C791D),
    emberShadow: Color(0x1F14110A),
    accent: Color(0xFFD4AF37),
    accentSoft: Color(0x26D4AF37),
    brass: Color(0xFF9C791D),
    sage: Color(0xFF3A8F5C),
    sageSoft: Color(0x1F3A8F5C),
    mutedFill: Color(0xFFEBE4D2),
    heatEmpty: Color(0xFFE6DEC9),
    info: Color(0xFF3268A0),
    warn: Color(0xFF9C791D),
    danger: Color(0xFFD65A5A),
  );

  @override
  GymColors copyWith({
    Color? pageBg,
    Color? bg,
    Color? bgRaised,
    Color? bgRaised2,
    Color? border,
    Color? navBg,
    Color? text,
    Color? textSecondary,
    Color? textTertiary,
    Color? ember,
    Color? emberDeep,
    Color? onEmber,
    Color? emberSoft,
    Color? emberShadow,
    Color? accent,
    Color? accentSoft,
    Color? brass,
    Color? sage,
    Color? sageSoft,
    Color? mutedFill,
    Color? heatEmpty,
    Color? info,
    Color? warn,
    Color? danger,
  }) {
    return GymColors(
      pageBg: pageBg ?? this.pageBg,
      bg: bg ?? this.bg,
      bgRaised: bgRaised ?? this.bgRaised,
      bgRaised2: bgRaised2 ?? this.bgRaised2,
      border: border ?? this.border,
      navBg: navBg ?? this.navBg,
      text: text ?? this.text,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      ember: ember ?? this.ember,
      emberDeep: emberDeep ?? this.emberDeep,
      onEmber: onEmber ?? this.onEmber,
      emberSoft: emberSoft ?? this.emberSoft,
      emberShadow: emberShadow ?? this.emberShadow,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      brass: brass ?? this.brass,
      sage: sage ?? this.sage,
      sageSoft: sageSoft ?? this.sageSoft,
      mutedFill: mutedFill ?? this.mutedFill,
      heatEmpty: heatEmpty ?? this.heatEmpty,
      info: info ?? this.info,
      warn: warn ?? this.warn,
      danger: danger ?? this.danger,
    );
  }

  @override
  GymColors lerp(GymColors? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return GymColors(
      pageBg: c(pageBg, other.pageBg),
      bg: c(bg, other.bg),
      bgRaised: c(bgRaised, other.bgRaised),
      bgRaised2: c(bgRaised2, other.bgRaised2),
      border: c(border, other.border),
      navBg: c(navBg, other.navBg),
      text: c(text, other.text),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      ember: c(ember, other.ember),
      emberDeep: c(emberDeep, other.emberDeep),
      onEmber: c(onEmber, other.onEmber),
      emberSoft: c(emberSoft, other.emberSoft),
      emberShadow: c(emberShadow, other.emberShadow),
      accent: c(accent, other.accent),
      accentSoft: c(accentSoft, other.accentSoft),
      brass: c(brass, other.brass),
      sage: c(sage, other.sage),
      sageSoft: c(sageSoft, other.sageSoft),
      mutedFill: c(mutedFill, other.mutedFill),
      heatEmpty: c(heatEmpty, other.heatEmpty),
      info: c(info, other.info),
      warn: c(warn, other.warn),
      danger: c(danger, other.danger),
    );
  }
}

extension GymColorsX on BuildContext {
  GymColors get gc =>
      Theme.of(this).extension<GymColors>() ??
      (Theme.of(this).brightness == Brightness.light
          ? GymColors.light
          : GymColors.dark);
}
