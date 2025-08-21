import 'package:flutter/material.dart';

const Color primaryColor = Color(0xFF6D56B1); // Màu tím nhấn
const Color primaryContainerColor = Color(0xFF393158); // Màu nền của các Todo Card
const Color backgroundColor = Color(0xFF201D2E); // Màu nền chính của ứng dụng
const Color surfaceColor = Color(0xFF2A283A); // Màu nền của sidebar và các bề mặt khác
const Color onTextColor = Color(0xFFEAEAF2); // Màu chữ chính

final darkTheme = ThemeData(
  // --- CÀI ĐẶT CHUNG ---
  brightness: Brightness.dark,
  scaffoldBackgroundColor: backgroundColor,
  fontFamily: 'Segoe UI', // Hoặc bất kỳ font nào bạn thích

  // --- HỆ THỐNG MÀU SẮC CHÍNH (COLOR SCHEME) ---
  // Sử dụng ColorScheme để có tính nhất quán cao
  colorScheme: const ColorScheme.dark(
    primary: primaryColor,
    onPrimary: Colors.white,
    primaryContainer: primaryContainerColor,
    onPrimaryContainer: onTextColor,
    secondary: primaryColor, // Có thể dùng màu khác nếu muốn
    onSecondary: Colors.white,
    surface: surfaceColor, // Màu cho Card, Dialog, Menu
    onSurface: onTextColor,
    error: Colors.redAccent,
    onError: Colors.white,
  ),

  // --- TÙY CHỈNH CHO CÁC WIDGET CỤ THỂ ---

  // AppBar Theme: Giống màu nền, không có shadow
  appBarTheme: const AppBarTheme(
    backgroundColor: backgroundColor,
    elevation: 0,
    scrolledUnderElevation: 0, // Quan trọng để giữ màu khi cuộn
    foregroundColor: onTextColor, // Màu cho tiêu đề và icon
  ),

  // Card Theme: Thiết lập màu nền và hình dạng mặc định cho Card
  cardTheme: CardThemeData(
    color: primaryContainerColor,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    margin: const EdgeInsets.symmetric(vertical: 4),
  ),

  // Nút bấm chính (như nút '+' trong sidebar)
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(vertical: 16),
    ),
  ),

  // Nút bấm nổi (Floating Action Button)
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: primaryColor,
    foregroundColor: Colors.white,
  ),

  // Checkbox Theme
  checkboxTheme: CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return primaryColor; // Màu khi đã check
      }
      return onTextColor; // Màu của viền khi chưa check
    }),
    checkColor: WidgetStateProperty.all(Colors.white), // Màu của dấu check
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
  ),

  // Icon Theme
  iconTheme: const IconThemeData(
    color: onTextColor,
    size: 20,
  ),
  
  // Theme cho TextField khi edit
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: backgroundColor.withValues(alpha: 0.5),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: primaryColor),
    ),
  ),

  // Theme cho всác menu (ví dụ menu Edit/Delete)
  popupMenuTheme: PopupMenuThemeData(
    color: surfaceColor,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  ),

  // Theme cho Divider
  dividerTheme: DividerThemeData(
    color: Colors.white.withValues(alpha: 0.1),
    thickness: 1,
  ),
);

