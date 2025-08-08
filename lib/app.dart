import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/screens/todo_screen.dart';
import 'package:todo_app/theme.dart';

/// Widget MyApp dùng chung cho cả hai nền tảng.
/// Nó được đặt trong một tệp riêng để tránh lặp lại code.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        title: 'Todo App',
        debugShowCheckedModeBanner: false,

        // Theme cho chế độ sáng
        theme: AppTheme.lightTheme,

        // Theme cho chế độ tối
        darkTheme: AppTheme.darkTheme,

        // Tự động chọn theme dựa trên cài đặt hệ thống
        themeMode: ThemeMode.system,

        // Màn hình chính của ứng dụng
        home: const TodoScreen(),
      ),
    );
  }
}
