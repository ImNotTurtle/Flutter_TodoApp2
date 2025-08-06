import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Quản lý index của tab đang được chọn trong sidebar.
final selectedTabIndexProvider = StateProvider<int>((ref) => 0);

/// Quản lý trạng thái hiển thị của sidebar trên desktop/tablet.
final isSidebarVisibleProvider = StateProvider<bool>((ref) => true);

/// Quản lý trạng thái "chỉnh sửa" (edit mode) chung của màn hình.
final isEditableProvider = StateProvider<bool>((ref) => false);
