import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/widgets/todo_task_time_widget.dart';

/// Widget hiển thị một mục công việc trong danh sách.
class TodoTile extends ConsumerStatefulWidget {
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

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _TodoTileState();
  }
}

class _TodoTileState extends ConsumerState<TodoTile>
    with AutomaticKeepAliveClientMixin {
  bool _isEditing = false;
  final _titleController = TextEditingController();

  @override
  bool get wantKeepAlive => _isEditing ? true : false; //giữ widget state nếu đang edit

  @override
  void initState() {
    super.initState();
  }

  void cancelChanges() {
    setState(() {
      _isEditing = false;
    });
  }

  void saveChanges() {
    ref
        .read(todoProvider(widget.groupId).notifier)
        .updateTodo(id: widget.todoId, newTitle: _titleController.text);
    setState(() {
      _isEditing = false;
    });
  }

  void startEditing(TodoItem todo) {
    setState(() {
      _isEditing = true;
      _titleController.text = todo.title;
    });
  }

  /// Hiển thị dialog xác nhận xóa.
  void showDeleteConfirmationDialog(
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
  void showOptionsMenu(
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
          onTap: () => startEditing(todo),
          child: const ListTile(leading: Icon(Icons.edit), title: Text('Edit')),
        ),
        PopupMenuItem(
          onTap: () => showDeleteConfirmationDialog(context, todo, notifier),
          child: const ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text('Delete'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    //Phục hồi trạng thái khi trạng thái parent thay đổi
    if (widget.editable == false) {
      _isEditing = false;
    }

    final todo = ref.watch(
      todoProvider(widget.groupId).select((asyncTodos) {
        return asyncTodos.value?.firstWhere(
          (item) => item.id == widget.todoId,
          orElse: () => TodoItem.error,
        );
      }),
    );

    if (todo == null || todo.isError) {
      return const SizedBox.shrink();
    }

    final todoNotifier = ref.read(todoProvider(widget.groupId).notifier);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final bool isCompleted = todo.isCompleted;
    final primaryColor =
        _isEditing
            ? Theme.of(context).colorScheme.onPrimary
            : colorScheme.primaryContainer;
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

    return Padding(
      padding: const EdgeInsets.only(right: 8.0, bottom: 4.0),
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4.0),
        color: tileColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: ListTile(
          leading: buildLeading(context, widget.displayIndex, textStyle),
          title:
              _isEditing
                  ? TextField(
                    maxLines: null,
                    controller: _titleController,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Todo title',
                    ),
                  )
                  : Text(todo.title, style: textStyle),
          subtitle: buildSubtitle(context, todo, todoNotifier),
          trailing: buildTrailing(context, todo, todoNotifier, isCompleted),
          onTap:
              widget.editable
                  ? null
                  : () {
                    todoNotifier.updateTodoCompleteState(todo.id, !isCompleted);
                  },
        ),
      ),
    );
  }

  Widget buildLeading(BuildContext context, int index, TextStyle textStyle) {
    if (widget.editable) {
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

  Widget buildTrailing(
    BuildContext context,
    TodoItem todo,
    TodoNotifier notifier,
    bool isCompleted,
  ) {
    if (widget.editable) {
      if (_isEditing) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.check, color: Colors.green),
              onPressed: () {
                saveChanges();
              },
            ),
            IconButton(
              icon: Icon(
                Icons.close,
                color: Theme.of(ref.context).colorScheme.error,
              ),
              onPressed: () {
                cancelChanges();
              },
            ),
          ],
        );
      } else {
        return Builder(
          builder: (buttonContext) {
            return IconButton(
              icon: const Icon(Icons.arrow_forward_ios_outlined),
              iconSize: 14,
              tooltip: 'More options',
              onPressed: () => showOptionsMenu(buttonContext, todo, notifier),
            );
          },
        );
      }
    } else {
      return Checkbox(
        value: isCompleted,
        onChanged: (newValue) {
          notifier.updateTodoCompleteState(todo.id, newValue ?? false);
        },
      );
    }
  }

  Widget? buildSubtitle(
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
