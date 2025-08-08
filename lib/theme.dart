import 'package:flutter/material.dart';

class AppTheme {
  // --- THEME CHO CHẾ ĐỘ TỐI (DARK MODE) - GAM MÀU TÍM ---
  static final ThemeData darkTheme = _buildTheme(
    seedColor: Colors.deepPurple,
    brightness: Brightness.dark,
  );

  // --- THEME CHO CHẾ ĐỘ SÁNG (LIGHT MODE) - GAM MÀU XANH DƯƠNG ---
  static final ThemeData lightTheme = _buildTheme(
    seedColor: Colors.blue,
    brightness: Brightness.light,
  );

  // --- HÀM XÂY DỰNG THEME TRUNG TÂM ---
  static ThemeData _buildTheme({
    required Color seedColor,
    required Brightness brightness,
  }) {
    // 1. Tạo bảng màu đầy đủ từ một màu gốc duy nhất
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,

      // Tùy chỉnh theme mặc định cho Card
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        // Màu mặc định cho Card sẽ hơi khác màu nền để tạo sự tách biệt
        color:
            (brightness == Brightness.dark)
                ? colorScheme.surfaceContainer
                : colorScheme.surface,
      ),

      // Tùy chỉnh theme cho AppBar
      appBarTheme: AppBarTheme(
        // Làm cho AppBar hòa vào nền, giống như thiết kế của bạn
        backgroundColor: Colors.transparent,
        elevation: 0,
        // Màu chữ và icon trên AppBar sẽ tự động được chọn (onSurface)
        foregroundColor: colorScheme.onSurface,
      ),

      // Tùy chỉnh theme cho FloatingActionButton
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.tertiaryContainer,
        foregroundColor: colorScheme.onTertiaryContainer,
        elevation: 2,
      ),

      // Tùy chỉnh theme cho các nút
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colorScheme.primary),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
        ),
      ),
    );
  }
}
