import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:intl/intl.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/screens/add_edit_todo_item_screen.dart';
import 'package:todo_app/widgets/todo_task_time_widget.dart';

/// Widget hiển thị một mục công việc trong danh sách.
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

  /// Điều hướng đến màn hình chỉnh sửa.
  void _navigateToEditScreen(BuildContext context, TodoItem todo) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (ctx) => AddEditTodoItemScreen.edit(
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
    final RenderBox button = context.findRenderObject() as RenderBox;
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
          onTap: () => _navigateToEditScreen(context, todo),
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
    final todo = ref.watch(
      todoProvider(groupId).select((asyncTodos) {
        return asyncTodos.value?.firstWhere(
          (item) => item.id == todoId,
          orElse: () => TodoItem.error,
        );
      }),
    );

    if (todo == null || todo.isError) {
      return const SizedBox.shrink();
    }

    final todoNotifier = ref.read(todoProvider(groupId).notifier);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final bool isCompleted = todo.isCompleted;
    final primaryColor = colorScheme.primaryContainer;
    final onPrimaryColor = colorScheme.onPrimaryContainer;

    final tileColor =
        isCompleted
            ? primaryColor.withValues(alpha: 0.5) // Làm mờ nền khi hoàn thành
            : primaryColor; // Màu nền mặc định cho mỗi tile

    final textStyle =
        (isCompleted
            ? textTheme.bodyLarge?.copyWith(
              decoration: TextDecoration.lineThrough,
              color: onPrimaryColor.withValues(alpha: 0.5),
            )
            : textTheme.bodyLarge) ??
        TextStyle(color: onPrimaryColor);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      color: tileColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: _buildLeading(context, displayIndex, textStyle),
        title: Text(todo.title, style: textStyle),
        subtitle: _buildSubtitle(context, todo, todoNotifier),
        trailing: _buildTrailing(context, todo, todoNotifier, isCompleted),
        onTap:
            editable
                ? null
                : () {
                  todoNotifier.updateTodoCompleteState(todo.id, !isCompleted);
                },
      ),
    );
  }

  Widget _buildLeading(BuildContext context, int index, TextStyle textStyle) {
    if (editable) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReorderableDragStartListener(
            index: index,
            child: const Icon(Icons.drag_indicator, color: Colors.grey),
          ),
          const SizedBox(width: 8),
          Text(
            (index + 1).toString(),
            style: textStyle.copyWith(decoration: TextDecoration.none),
          ),
        ],
      );
    } else {
      return Text(
        (index + 1).toString(),
        style: textStyle.copyWith(decoration: TextDecoration.none),
      );
    }
  }

  Widget _buildTrailing(
    BuildContext context,
    TodoItem todo,
    TodoNotifier notifier,
    bool isCompleted,
  ) {
    if (editable) {
      return Builder(
        builder: (buttonContext) {
          return IconButton(
            icon: const Icon(Icons.arrow_forward_ios_outlined),
            iconSize: 14,
            tooltip: 'More options',
            onPressed: () => _showOptionsMenu(buttonContext, todo, notifier),
          );
        },
      );
    } else {
      return Checkbox(
        value: isCompleted,
        onChanged: (newValue) {
          notifier.updateTodoCompleteState(todo.id, newValue ?? false);
        },
      );
    }
  }

  Widget? _buildSubtitle(
    BuildContext context,
    TodoItem currentTodo,
    TodoNotifier notifier,
  ) {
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
