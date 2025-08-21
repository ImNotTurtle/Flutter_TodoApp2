import 'dart:developer'; // Để sử dụng hàm log

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_group.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/services/supabase_service.dart';

class TodoGroupNotifier extends AsyncNotifier<List<TodoGroup>> {
  @override
  Future<List<TodoGroup>> build() async {
    final supabaseService = ref.read(supabaseServiceProvider);
    return await supabaseService.getTodoGroups();
  }

  /// Tạo một group mới, áp dụng logic rollback an toàn.
  /// Nếu thêm thành công thì trả về index của group mới được add, nếu lỗi thì trả về -1.
  Future<int> createGroup(TodoGroup newGroup) async {
    final supabaseService = ref.read(supabaseServiceProvider);

    // Lấy state hiện tại, nếu chưa có dữ liệu thì không làm gì cả
    final groups = state.valueOrNull;
    if (groups == null) return -1; // Trả về -1 nếu state chưa sẵn sàng

    // 1. Sao lưu trạng thái gốc để rollback khi cần
    final originalState = groups.map((g) => g.copyWith()).toList();

    // 2. Cập nhật UI một cách lạc quan
    state = const AsyncLoading(); // Hiển thị trạng thái loading trong khi chờ

    try {
      // 3. Gọi API để tạo group trên database
      final createdGroupFromDb = await supabaseService.createTodoGroup(
        newGroup,
      );

      // 4. Nếu thành công, làm mới để lấy dữ liệu chính xác từ DB
      ref.invalidateSelf();

      // 5. Chờ cho provider build lại xong và lấy danh sách mới nhất
      final freshGroups = await ref.read(todoGroupProvider.future);

      // 6. Tìm index của group vừa tạo trong danh sách mới
      // Sử dụng ID thật từ DB để tìm kiếm chính xác
      final newIndex = freshGroups.indexWhere(
        (g) => g.id == createdGroupFromDb.id,
      );

      return newIndex; // newIndex có thể là -1 nếu không tìm thấy
    } catch (e, stackTrace) {
      log('Failed to create group: $e');
      // 7. Nếu thất bại, rollback về trạng thái gốc
      state = AsyncData(originalState);
      // Sau đó phát ra lỗi
      state = AsyncError(e, stackTrace);
      return -1;
    }
  }

  /// Xóa một group và cập nhật UI sau khi thành công.
  Future<void> deleteGroup(String groupId) async {
    final supabaseService = ref.read(supabaseServiceProvider);
    final groups = state.valueOrNull;
    if (groups == null) return;

    state = const AsyncLoading<List<TodoGroup>>().copyWithPrevious(state);

    try {
      await supabaseService.deleteTodoGroup(groupId);

      // Vô hiệu hóa provider con để dọn dẹp
      ref.invalidate(todoProvider(groupId));

      // NẾU thành công, cập nhật lại UI bằng cách lọc ra group đã xóa
      final currentState = state.valueOrNull ?? [];
      final newState = currentState.where((g) => g.id != groupId).toList();
      state = AsyncData(newState);
    } catch (e, stackTrace) {
      log('Failed to delete group: $e');
      // Nếu thất bại, phát ra lỗi trong khi vẫn giữ lại dữ liệu cũ
      state = AsyncValue<List<TodoGroup>>.error(
        e,
        stackTrace,
      ).copyWithPrevious(state);
    }
  }

  /// Cập nhật tiêu đề group, áp dụng logic rollback an toàn.
  Future<void> updateGroup(TodoGroup editedGroup) async {
    final supabaseService = ref.read(supabaseServiceProvider);

    final groups = state.valueOrNull;
    if (groups == null) return;

    // 1. Sao lưu trạng thái gốc
    final originalState = groups.map((g) => g.copyWith()).toList();

    // 2. Cập nhật UI lạc quan
    final optimisticState = [
      for (final group in originalState)
        if (group.id == editedGroup.id)
          group.copyWith(title: editedGroup.title)
        else
          group,
    ];
    state = AsyncData(optimisticState);

    try {
      // 3. Gọi API
      await supabaseService.updateTodoGroupTitle(editedGroup);
    } catch (e, stackTrace) {
      log('Failed to update group title: $e');
      // 4. Nếu thất bại, rollback về trạng thái gốc
      state = AsyncData(originalState);
      // Sau đó phát ra lỗi
      state = AsyncError(e, stackTrace);
    }
  }
}

// Giữ nguyên cách khai báo provider
final todoGroupProvider =
    AsyncNotifierProvider<TodoGroupNotifier, List<TodoGroup>>(
      TodoGroupNotifier.new,
    );
