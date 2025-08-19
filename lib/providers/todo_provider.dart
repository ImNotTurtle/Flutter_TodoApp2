import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/services/supabase_service.dart';

class TodoNotifier extends FamilyAsyncNotifier<List<TodoItem>, String> {
  // Lưu trữ trạng thái ban đầu để có thể hoàn tác
  List<TodoItem> _initialItems = [];

  @override
  Future<List<TodoItem>> build(String groupId) async {
    final supabaseService = ref.read(supabaseServiceProvider);

    // 1. Tải danh sách phẳng (flat list) từ database
    final flatList = await supabaseService.getTodoItemsForGroup(groupId);

    if (flatList.isEmpty) {
      _initialItems = [];
      return [];
    }

    // 2. Tạo Map để tra cứu và cập nhật quan hệ cha-con hiệu quả
    final Map<String, TodoItem> todoMap = {
      for (var item in flatList) item.id: item,
    };

    // 3. Duyệt qua danh sách để gán ID con vào thuộc tính `subTodoIds` của cha
    for (final childItem in flatList) {
      if (childItem.parentId != null) {
        final parentItem = todoMap[childItem.parentId];
        if (parentItem != null) {
          final updatedParent = parentItem.copyWith(
            subTodoIds: [...parentItem.subTodoIds, childItem.id],
          );
          todoMap[parentItem.id] = updatedParent;
        }
      }
    }

    // 4. Chuyển Map lại thành List
    final processedItems = todoMap.values.toList();

    // 5. Sắp xếp danh sách cuối cùng theo thứ tự
    processedItems.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    // 6. Lưu lại trạng thái ban đầu
    _initialItems = processedItems.map((item) => item.copyWith()).toList();

    // 7. Trả về danh sách đã xử lý
    return processedItems;
  }

  /// Thêm một todo mới (gốc hoặc con) vào danh sách
  void addTodo({required String title, String? parentId}) {
    final currentList = state.valueOrNull ?? [];

    final orderIndex =
        parentId == null
            ? currentList.where((item) => item.parentId == null).length
            : currentList.where((item) => item.parentId == parentId).length;

    final newTodo = TodoItem(
      groupId: arg,
      title: title,
      parentId: parentId,
      orderIndex: orderIndex,
    );

    // Thêm item mới vào state
    final newList = [...currentList, newTodo];

    // Xử lý lại quan hệ cha-con ngay sau khi thêm
    if (parentId != null) {
      final parentIndex = newList.indexWhere((item) => item.id == parentId);
      if (parentIndex != -1) {
        final parent = newList[parentIndex];
        final updatedParent = parent.copyWith(
          subTodoIds: [...parent.subTodoIds, newTodo.id],
        );
        newList[parentIndex] = updatedParent;
      }
    }

    state = AsyncData(newList);
  }

  /// Cập nhật một todo item đã có
  void updateTodo(TodoItem updatedItem) {
    final currentList = state.valueOrNull ?? [];
    if (currentList.isEmpty) return;

    final index = currentList.indexWhere((item) => item.id == updatedItem.id);
    if (index != -1) {
      final newList = List<TodoItem>.from(currentList);
      newList[index] = updatedItem;
      state = AsyncData(newList);
    }
  }

  void updateTodoNoRebuild(TodoItem updatedItem) {
    final currentList = state.valueOrNull ?? [];
    if (currentList.isEmpty) return;

    final index = currentList.indexWhere((item) => item.id == updatedItem.id);
    if (index != -1) {
      // final newList = List<TodoItem>.from(currentList);
      // newList[index] = updatedItem;
      // state = AsyncData(newList);
      state.value?[index] = updatedItem;
    }
  }

  /// Xóa một todo và tất cả các todo con cháu của nó (xóa đệ quy)
  void deleteTodoAndChildren(String todoId) {
    final currentList = state.valueOrNull ?? [];
    if (currentList.isEmpty) return;

    final Set<String> idsToDelete = {todoId};
    final List<String> queue = [todoId]; // Dùng hàng đợi để duyệt cây

    while (queue.isNotEmpty) {
      final currentParentId = queue.removeAt(0);
      final children = currentList.where(
        (item) => item.parentId == currentParentId,
      );
      for (final child in children) {
        if (!idsToDelete.contains(child.id)) {
          idsToDelete.add(child.id);
          queue.add(child.id);
        }
      }
    }

    // Lọc ra danh sách mới không chứa các ID cần xóa
    final newList =
        currentList.where((item) => !idsToDelete.contains(item.id)).toList();
    state = AsyncData(newList);
  }

  // --- CÁC PHƯƠNG THỨC TIỆN ÍCH KHÁC ---

  void moveTodo(int oldIndex, int newIndex) {
    final items = state.valueOrNull;
    if (items == null) return;

    final newItems = List<TodoItem>.from(items);

    if (newIndex > oldIndex) newIndex -= 1;

    final item = newItems.removeAt(oldIndex);
    newItems.insert(newIndex, item);

    // Cập nhật lại orderIndex sau khi di chuyển
    final updatedListWithOrder = <TodoItem>[];
    for (int i = 0; i < newItems.length; i++) {
      updatedListWithOrder.add(newItems[i].copyWith(orderIndex: i));
    }

    state = AsyncData(updatedListWithOrder);
  }

  void startEdit() {
    _initialItems =
        state.valueOrNull?.map((item) => item.copyWith()).toList() ?? [];
  }

  Future<void> saveChanges() async {
    final currentFlatList = state.valueOrNull ?? [];
    final initialFlatList = _initialItems;
    final supabaseService = ref.read(supabaseServiceProvider);

    final List<Future> dbTasks = [];
    final currentIds = currentFlatList.map((e) => e.id).toSet();

    // Tìm các item đã bị xóa
    final deletedItems = initialFlatList.where(
      (item) => !currentIds.contains(item.id),
    );
    for (final item in deletedItems) {
      dbTasks.add(supabaseService.deleteTodoItem(item.id));
    }

    // Tìm các item đã được thêm hoặc cập nhật
    for (final currentItem in currentFlatList) {
      final initialItem = initialFlatList.firstWhere(
        (item) => item.id == currentItem.id,
        orElse: () => TodoItem.error,
      );
      // Nếu là item mới hoặc có sự thay đổi thì upsert
      if (initialItem.isError ||
          currentItem.hasChangesComparedTo(initialItem)) {
        dbTasks.add(supabaseService.upsertTodoItem(currentItem));
      }
    }

    if (dbTasks.isEmpty) return;

    state = const AsyncLoading();
    try {
      await Future.wait(dbTasks);
      ref.invalidateSelf(); // Tải lại dữ liệu từ server sau khi lưu thành công
      await future;
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
    }
  }

  void cancelChanges() {
    state = AsyncData(_initialItems);
  }

  TodoItem? findTodoById(String id) {
    return state.valueOrNull?.firstWhere((item) => item.id == id);
  }
}

// Định nghĩa provider
final todoProvider =
    AsyncNotifierProvider.family<TodoNotifier, List<TodoItem>, String>(
      TodoNotifier.new,
    );
