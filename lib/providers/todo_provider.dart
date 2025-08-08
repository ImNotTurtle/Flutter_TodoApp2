import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/services/supabase_service.dart';

class TodoNotifier extends FamilyAsyncNotifier<List<TodoItem>, String> {
  List<TodoItem> _initialItems = [];

  @override
  Future<List<TodoItem>> build(String groupId) async {
    final supabaseService = ref.read(supabaseServiceProvider);
    final todoItems = await supabaseService.getTodoItemsForGroup(groupId);
    todoItems.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    _initialItems = todoItems.map((item) => item.copyWith()).toList();
    return todoItems;
  }

  void startEdit() {
    _initialItems =
        state.valueOrNull?.map((item) => item.copyWith()).toList() ?? [];
  }

  void createTodo() {
    final groupId = arg;
    final item = TodoItem.createDummy(
      groupId: groupId,
      orderIndex: (state.valueOrNull ?? []).length + 1,
    );
    addTodo(item);
  }

  void addTodo(TodoItem todo) {
    final previousState = state.valueOrNull ?? [];
    todo.orderIndex = previousState.length + 1;
    state = AsyncData([...previousState, todo]);
  }

  TodoItem? findTodoById(String id) {
    final items = state.valueOrNull;
    if (items == null) return null;
    try {
      return items.firstWhere((item) => item.id == id);
    } catch (e) {
      return null;
    }
  }

  void deleteTodo(String todoId) {
    final items = state.valueOrNull;
    if (items == null) return;

    final newItems = items.where((item) => item.id != todoId).toList();

    state = AsyncData(newItems);
  }

  void moveTodo(int oldIndex, int newIndex) {
    final items = state.valueOrNull;
    if (items == null) return;

    // Tạo một bản sao có thể thay đổi của danh sách
    final newItems = items.map((e) => e.copyWith()).toList();

    // 1. Điều chỉnh index khi di chuyển một mục xuống dưới
    // Đây là yêu cầu chuẩn khi làm việc với callback onReorder của ReorderableListView
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    // 2. Di chuyển item trong danh sách
    // Xóa item ở vị trí cũ và chèn nó vào vị trí mới
    final item = newItems.removeAt(oldIndex);
    newItems.insert(newIndex, item);

    // 3. Cập nhật lại `orderIndex` cho tất cả các item trong danh sách
    // để phản ánh đúng thứ tự mới của chúng.
    for (int i = 0; i < newItems.length; i++) {
      newItems[i] = newItems[i].copyWith(orderIndex: i);
    }

    // 4. Cập nhật state của provider với danh sách đã được sắp xếp lại
    state = AsyncData(newItems);
  }

  void updateTodo({
    required String id,
    String? newTitle,
    bool? isCompleted,
    bool? includeTime,
    DateTime? newDate,
    TimeOfDay? newTime,
    int? orderIndex,
    bool rebuild = true,
  }) {
    final items = state.valueOrNull;
    if (items == null) return;

    final index = items.indexWhere((todo) => todo.id == id);
    if (index == -1) return;

    final newItems = items.map((e) => e.copyWith()).toList();
    final itemToUpdate = newItems[index];

    final updatedItem = itemToUpdate.copyWith(
      title: newTitle,
      isCompleted: isCompleted,
      includeTime: includeTime,
      date: newDate,
      orderIndex: orderIndex,
    );

    if (newTime != null) {
      updatedItem.time = newTime;
    }

    newItems[index] = updatedItem;

    if (rebuild) {
      state = AsyncData(newItems);
    } else {
      state = AsyncData(newItems);
    }
  }

  Future<void> updateTodoCompleteState(String todoId, bool isCompleted) async {
    final supabaseService = ref.read(supabaseServiceProvider);
    final items = state.valueOrNull;
    if (items == null) return;

    final index = items.indexWhere((item) => item.id == todoId);
    if (index == -1) return;

    final originalState = items.map((e) => e.copyWith()).toList();

    final optimisticState = items.map((e) => e.copyWith()).toList();
    final itemToUpdate = optimisticState[index].copyWith(
      isCompleted: isCompleted,
    );
    optimisticState[index] = itemToUpdate;

    state = AsyncData(optimisticState);

    try {
      await supabaseService.upsertTodoItem(itemToUpdate);
    } catch (e, stackTrace) {
      log('Failed to update todo complete state: $e');
      state = AsyncData(originalState);
      state = AsyncError(e, stackTrace);
    }
  }

  Future<void> saveChanges() async {
    final groupId = arg;
    final currentFlatList = state.valueOrNull ?? [];
    final initialFlatList = _initialItems;
    final supabaseService = ref.read(supabaseServiceProvider);

    final List<Future> dbTasks = [];

    final currentIds = currentFlatList.map((e) => e.id).toSet();
    final deletedItems = initialFlatList.where(
      (item) => !currentIds.contains(item.id),
    );
    for (final item in deletedItems) {
      dbTasks.add(supabaseService.deleteTodoItem(item.id));
    }

    for (final currentItem in currentFlatList) {
      final initialItem = initialFlatList.firstWhere(
        (item) => item.id == currentItem.id,
        orElse: () => TodoItem.error,
      );
      if (initialItem.isError ||
          currentItem.hasChangesComparedTo(initialItem)) {
        dbTasks.add(supabaseService.upsertTodoItem(currentItem));
      }
    }

    if (dbTasks.isEmpty) {
      log('No changes to save for group $groupId');
      return;
    }

    state = const AsyncLoading();
    try {
      await Future.wait(dbTasks);
      ref.invalidateSelf();
      await future;
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
    }
  }

  void cancelChanges() {
    state = AsyncData(_initialItems.map((item) => item.copyWith()).toList());
  }
}

final todoProvider =
    AsyncNotifierProvider.family<TodoNotifier, List<TodoItem>, String>(
      TodoNotifier.new,
    );
