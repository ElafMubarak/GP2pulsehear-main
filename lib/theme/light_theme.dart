import 'package:flutter/material.dart';
import 'package:pulse_hear/util/app_constants.dart';

ThemeData lightTheme = ThemeData(
  fontFamily: AppConstants.fontFamily,
  brightness: Brightness.light,

  // 🎨 ألوان الهوية البصرية للعبة "خُدعة أم أمان؟"
  scaffoldBackgroundColor: const Color(0xFFF1F5F9), // خلفية فاتحة مائلة للأزرق
  primaryColor: const Color(0xFF191834),            // أخضر أمان (متناسق مع الاسبلاش)
  primaryColorDark: const Color(0xFF166534),        // أخضر أغمق للأشياء المهمة
  disabledColor: const Color(0xFFCBD5E1),           // رمادي مزرق للعناصر المعطّلة
  dividerColor: const Color(0xFFE2E8F0),            // لون الفواصل
  shadowColor: Colors.black.withValues(alpha: 0.05),

  // 🧭 الانتقالات بين الصفحات
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  ),

  // 📝 النصوص
  textTheme: const TextTheme(
    bodyLarge: TextStyle(
      color: Color(0xFF020617), // نص أساسي غامق
      fontWeight: FontWeight.w500,
      fontSize: 16,
    ),
    bodyMedium: TextStyle(
      color: Color(0xFF111827),
      fontSize: 15,
    ),
    bodySmall: TextStyle(
      color: Color(0xFF6B7280),
      fontSize: 13,
    ),
    titleMedium: TextStyle(
      color: Color(0xFF020617),
      fontWeight: FontWeight.w700,
    ),
  ),

  // 🌈 مخطط الألوان العام (ColorScheme)
  colorScheme: const ColorScheme.light(
    primary: Color(0xFF15803D),    // اللون الأساسي للأزرار والعناصر التفاعلية
    secondary: Color(0xFFFACC15),  // أصفر تحذيري (مناسب لفكرة الخداع والتحذير)
    surface: Colors.white,         // خلفية الكروت
    error: Color(0xFFEF4444),      // أحمر للأخطاء
    onPrimary: Colors.white,       // لون النص فوق الأزرار الخضراء
    onSecondary: Color(0xFF1F2933),
    outline: Color(0xFFE2E8F0),
    onSurface: Color(0xFF020617),
  ),

  // 🟩 الأزرار الأساسية
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF15803D),
      foregroundColor: Colors.white,
      textStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 28),
      elevation: 1.5,
    ),
  ),

  // 🔘 الأزرار النصية
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: const Color(0xFF15803D),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
  ),

  // 🩶 الحقول النصية
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFFF9FAFB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    hintStyle: const TextStyle(
      color: Color(0xFF9CA3AF),
      fontSize: 14,
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.1),
      borderRadius: BorderRadius.circular(12),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Color(0xFF15803D), width: 1.4),
      borderRadius: BorderRadius.circular(12),
    ),
    errorBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
      borderRadius: BorderRadius.circular(12),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.4),
      borderRadius: BorderRadius.circular(12),
    ),
  ),

  // 🪶 الكروت والحوارات
  cardColor: Colors.white,
  dialogTheme: const DialogThemeData(backgroundColor: Color(0xFFF9FAFB)),

  // 🖌️ الظلال / الحدود المخصصة
  extensions: <ThemeExtension<dynamic>>[
    const CustomColors(
      borderColor: Color(0xFFE2E8F0),
    ),
  ],
);

@immutable
class CustomColors extends ThemeExtension<CustomColors> {
  final Color? borderColor;
  const CustomColors({this.borderColor});

  @override
  CustomColors copyWith({Color? borderColor}) {
    return CustomColors(borderColor: borderColor ?? this.borderColor);
  }

  @override
  CustomColors lerp(ThemeExtension<CustomColors>? other, double t) {
    if (other is! CustomColors) return this;
    return CustomColors(
      borderColor: Color.lerp(borderColor, other.borderColor, t),
    );
  }
}
