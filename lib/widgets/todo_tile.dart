import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:intl/intl.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/screens/add_edit_todo_item_screen.dart';
import 'package:todo_app/widgets/todo_task_time_widget.dart';

/// Widget hiển thị một mục công việc trong danh sách.
/// Logic đã được đơn giản hóa, không còn các class con riêng biệt.
class TodoTile extends ConsumerWidget {
  const TodoTile({
    super.key,
    required this.displayIndex,
    required this.todoId,
    required this.groupId,
    required this.editable,
  });

  final int displayIndex;
  final String todoId;
  final String groupId;
  final bool editable;

  /// Hiển thị dialog chỉnh sửa (hiện tại là placeholder).
  void _showEditDialog(BuildContext context, TodoItem todo) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (context) => AddEditTodoItemScreen.edit(
              todoId: todo.id,
              groupId: todo.groupId,
            ),
      ),
    );
  }

  /// Hiển thị dialog xác nhận xóa.
  void _showDeleteConfirmationDialog(
    BuildContext context,
    TodoItem todo,
    TodoNotifier notifier,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Confirm Deletion'),
            content: Text('Bạn có chắc muốn xóa "${todo.title}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Không'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Có, Xóa'),
              ),
            ],
          ),
    );

    if (confirm == true) {
      notifier.deleteTodo(todo.id);
    }
  }

  /// Hiển thị menu tùy chọn Edit/Delete.
  void _showOptionsMenu(
    BuildContext context,
    TodoItem todo,
    TodoNotifier notifier,
  ) {
    // context ở đây là của Builder, giúp xác định đúng vị trí của nút IconButton
    final RenderBox button = context.findRenderObject() as RenderBox;
    // SỬA LỖI: Truy cập vào context của OverlayState để tìm RenderObject
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    showMenu(
      context: context,
      position: position,
      items: [
        PopupMenuItem(
          onTap: () => _showEditDialog(context, todo),
          child: const ListTile(leading: Icon(Icons.edit), title: Text('Edit')),
        ),
        PopupMenuItem(
          onTap: () => _showDeleteConfirmationDialog(context, todo, notifier),
          child: const ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text('Delete'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todoAsync = ref.watch(todoProvider(groupId));
    final todo = todoAsync.value?.firstWhere(
      (t) => t.id == todoId,
      orElse: () => TodoItem.error,
    );

    if (todo == null || todo == TodoItem.error) {
      return const SizedBox.shrink();
    }

    final todoNotifier = ref.read(todoProvider(groupId).notifier);
    final cardTheme = Theme.of(context).cardTheme;
    final Color cardColor =
        todo.isCompleted
            ? Theme.of(context).colorScheme.surface.withValues(alpha: 0.7)
            : cardTheme.color ?? Theme.of(context).colorScheme.surface;

    final TextStyle textStyle = TextStyle(
      color:
          todo.isCompleted
              ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)
              : Theme.of(context).colorScheme.onSurface,
      decoration:
          todo.isCompleted ? TextDecoration.lineThrough : TextDecoration.none,
      decorationColor: Theme.of(
        context,
      ).colorScheme.onSurface.withValues(alpha: 0.6),
    );

    return Card(
      margin: cardTheme.margin,
      elevation: cardTheme.elevation,
      color: cardColor,
      shape: cardTheme.shape,
      child: ListTile(
        leading: _buildLeading(context, displayIndex, textStyle),
        title: Text(todo.title, style: textStyle),
        subtitle: _buildSubtitle(context, todo),
        trailing: _buildTrailing(context, todo, todoNotifier),
        onTap:
            editable
                ? null
                : () {
                  // Chỉ cho phép onTap khi không ở chế độ editable
                  final newState = !todo.isCompleted;
                  todoNotifier.updateTodoCompleteState(todo.id, newState);
                },
      ),
    );
  }

  Widget _buildLeading(BuildContext context, int index, TextStyle textStyle) {
    if (editable) {
      // Chỉ hiển thị drag handle ở chế độ editable
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReorderableDragStartListener(
            index: index,
            child: const Icon(Icons.drag_indicator, color: Colors.grey),
          ),
          const SizedBox(width: 8),
          Text((index + 1).toString(), style: textStyle),
        ],
      );
    } else {
      // Ở chế độ xem, chỉ hiển thị số thứ tự
      return Text((index + 1).toString(), style: textStyle);
    }
  }

  Widget _buildTrailing(
    BuildContext context,
    TodoItem todo,
    TodoNotifier notifier,
  ) {
    if (editable) {
      // Chế độ editable: hiển thị nút menu
      // Sử dụng Builder để có context chính xác cho việc định vị menu
      return Builder(
        builder: (buttonContext) {
          return IconButton(
            icon: const Icon(Icons.more_vert),
            tooltip: 'More options',
            onPressed: () => _showOptionsMenu(buttonContext, todo, notifier),
          );
        },
      );
    } else {
      // Chế độ non-editable: hiển thị checkbox
      return Checkbox(
        value: todo.isCompleted,
        onChanged: (newValue) {
          notifier.updateTodoCompleteState(todo.id, newValue ?? false);
        },
      );
    }
  }

  Widget? _buildSubtitle(BuildContext context, TodoItem currentTodo) {
    String datetimeFormatted =
        currentTodo.includeTime
            ? DateFormat('HH:mm dd/MM/yy').format(currentTodo.date)
            : DateFormat('dd/MM/yy').format(currentTodo.date);

    List<Widget> children = [];
    if (currentTodo.includeTime) {
      children.add(Text(datetimeFormatted));
    }
    if (currentTodo.taskTime != null) {
      children.add(
        TodoTaskTimeWidget(taskTime: currentTodo.taskTime, isEditable: false),
      );
    }
    if (children.isEmpty) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
