import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/widgets/todo_tile.dart';

// Lớp Controller: Chỉ chứa logic, không dính dáng tới UI.
class TodoTileController {
  final WidgetRef ref;
  final String groupId;
  final TextEditingController titleController;
  final Function(VoidCallback) setState; // Dùng để gọi setState của widget

  TodoTileController({
    required this.ref,
    required this.groupId,
    required this.titleController,
    required this.setState,
  });

  // Helper để truy cập notifier nhanh hơn
  TodoNotifier get _notifier => ref.read(todoProvider(groupId).notifier);

  void addSubtodo(String parentId, bool isExpanded) {
    _notifier.addTodo(parentId: parentId, title: '');
    if (!isExpanded) {
      // Yêu cầu widget build lại để mở rộng danh sách con
      setState(() {});
    }
  }

  void saveChanges(TodoItem currentTodo) {
    // Cho phép lưu tiêu đề rỗng
    final updatedTodo = currentTodo.copyWith(title: titleController.text);
    _notifier.updateTodo(updatedTodo);
    // Yêu cầu widget build lại để thoát chế độ chỉnh sửa
    setState(() {});
  }

  void deleteTodo(String todoId) {
    _notifier.deleteTodoAndChildren(todoId);
  }

  void toggleComplete(TodoItem todo) {
    _notifier.updateTodoCompletion(todo.id, !todo.isCompleted);
  }

    void moveItem({ required String draggedItemId, required String targetItemId, required DropPosition position }) {
    _notifier.moveItem(draggedItemId: draggedItemId, targetItemId: targetItemId, position: position);
  }
}