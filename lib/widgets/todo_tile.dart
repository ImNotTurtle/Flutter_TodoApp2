import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/todo_provider.dart';

class TodoTile extends ConsumerStatefulWidget {
  const TodoTile({
    super.key,
    required this.todoId,
    required this.groupId,
    required this.isEditable,
    required this.indexInList,
    this.level = 0,
  });

  final String todoId;
  final String groupId;
  final bool isEditable;
  final int indexInList;
  final int level;

  @override
  ConsumerState<TodoTile> createState() => _TodoTileState();
}

class _TodoTileState extends ConsumerState<TodoTile> {
  bool _isEditing = false;
  bool _isExpanded = true;
  final _titleController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _addSubtodo(TodoNotifier notifier, String parentId) {
    notifier.addTodo(parentId: parentId, title: '');
    if (!_isExpanded) setState(() => _isExpanded = true);
  }

  void _saveChanges(TodoItem currentTodo) {
    if (_titleController.text.trim().isEmpty) return;
    final notifier = ref.read(todoProvider(widget.groupId).notifier);
    final updatedTodo = currentTodo.copyWith(title: _titleController.text);
    notifier.updateTodo(updatedTodo);
    setState(() => _isEditing = false);
  }

  Color _getBackgroundColorForLevel(BuildContext context, int level) {
  // 1. Lấy màu gốc từ theme.
  final rootColor = Theme.of(context).colorScheme.primaryContainer;

  if (level == 0) {
    return rootColor;
  }

  // 2. Chuyển đổi màu gốc (RGB) sang HSL.
  final hslColor = HSLColor.fromColor(rootColor);

  // 3. Xác định mức độ thay đổi độ sáng cho mỗi cấp.
  // Ví dụ: mỗi cấp con sẽ tối hơn 5%.
  const double darknessStep = 0.08; 
  
  // 4. Tính toán độ sáng mới.
  // Dùng `(hslColor.lightness - level * darknessStep)` để mỗi cấp sâu hơn sẽ tối hơn.
  // `clamp(0.0, 1.0)` đảm bảo giá trị luôn nằm trong khoảng hợp lệ từ 0 (đen) đến 1 (trắng).
  final newLightness = (hslColor.lightness - level * darknessStep).clamp(0.0, 1.0);

  // 5. Tạo một màu HSL mới với độ sáng đã được điều chỉnh.
  final newHslColor = hslColor.withLightness(newLightness);

  // 6. Chuyển đổi màu HSL mới trở lại thành màu RGB để Flutter có thể sử dụng.
  return newHslColor.toColor();
}

  @override
  Widget build(BuildContext context) {
    // *** TỐI ƯU HÓA: Chỉ watch và rebuild khi TodoItem cụ thể này thay đổi ***
    final todo = ref.watch(
      todoProvider(widget.groupId).select((asyncTodos) {
        // Tìm item tương ứng trong danh sách phẳng
        return asyncTodos.value?.firstWhere(
          (item) => item.id == widget.todoId,
          orElse: () => TodoItem.error, // Trả về item lỗi nếu không tìm thấy
        );
      }),
    );
    // --------------------------------------------------------------------

    // Nếu không tìm thấy todo (có thể đã bị xóa), không render gì cả
    if (todo == null || todo.isError) {
      return const SizedBox.shrink();
    }

    // Cập nhật text controller nếu tiêu đề thay đổi từ bên ngoài
    if (!_isEditing && _titleController.text != todo.title) {
      _titleController.text = todo.title;
    }

    if (!widget.isEditable && _isEditing) {
      _isEditing = false;
    }

    final notifier = ref.read(todoProvider(widget.groupId).notifier);
    final childIds = todo.subTodoIds;
    final hasChildren = childIds.isNotEmpty;
    final theme = Theme.of(context);
    final backgroundColor = _getBackgroundColorForLevel(context, widget.level);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          margin: EdgeInsets.only(left: widget.level * 16.0, top: 4, bottom: 4),
          color: backgroundColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Row(
            children: [
              _buildLeading(todo),
              if (hasChildren)
                SizedBox(
                  width: 24,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      _isExpanded ? Icons.expand_more : Icons.chevron_right,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _isExpanded = !_isExpanded),
                  ),
                )
              else
                const SizedBox(width: 24),
              Expanded(
                child:
                    _isEditing
                        ? TextField(
                          maxLines: null,
                          controller: _titleController,
                          autofocus: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'Enter title...',
                          ),
                          style: const TextStyle(fontSize: 16),
                          onSubmitted: (_) => _saveChanges(todo),
                        )
                        : GestureDetector(
                          onTap:
                              widget.isEditable
                                  ? null
                                  : () => notifier.updateTodo(
                                    todo.copyWith(
                                      isCompleted: !todo.isCompleted,
                                    ),
                                  ),
                          onLongPress:
                              widget.isEditable
                                  ? () => setState(() => _isEditing = true)
                                  : null,
                          child: Text(
                            todo.title.isEmpty ? '(No title)' : todo.title,
                            style: TextStyle(
                              fontSize: 16,
                              decoration:
                                  todo.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                              color:
                                  todo.isCompleted
                                      ? Colors.grey.shade600
                                      : theme.textTheme.bodyLarge?.color,
                              fontStyle:
                                  todo.title.isEmpty
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                            ),
                          ),
                        ),
              ),
              _buildTrailingActions(notifier, todo),
            ],
          ),
        ),
        if (_isExpanded && hasChildren)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: childIds.length,
                itemBuilder: (context, index) {
                  final childId = childIds[index];
                  return TodoTile(
                    key: ValueKey(childId),
                    todoId: childId,
                    groupId: widget.groupId,
                    isEditable: widget.isEditable,
                    indexInList: index,
                    level: widget.level + 1,
                  );
                },
                onReorder: (oldIndex, newIndex) {
                  // Logic reorder con
                },
              ),
              if (widget.isEditable) _buildAddSubTaskButton(notifier, todo.id),
            ],
          ),
      ],
    );
  }

  Widget _buildLeading(TodoItem todo) {
    return SizedBox(
      width: 48,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.isEditable)
            ReorderableDragStartListener(
              index: widget.indexInList,
              child: const Icon(
                Icons.drag_handle,
                size: 20,
                color: Colors.grey,
              ),
            ),
          const SizedBox(width: 4),
          Text(
            '${widget.indexInList + 1}',
            style: TextStyle(color: todo.isCompleted ? Colors.grey.shade600 : Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildTrailingActions(TodoNotifier notifier, TodoItem todo) {
    if (!widget.isEditable) {
      return Checkbox(
        value: todo.isCompleted,
        onChanged:
            (val) =>
                notifier.updateTodo(todo.copyWith(isCompleted: val ?? false)),
      );
    }
    if (_isEditing) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.check, color: Colors.green),
            onPressed: () => _saveChanges(todo),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.red),
            onPressed: () {
              setState(() {
                _isEditing = false;
                _titleController.text = todo.title;
              });
            },
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.add_task_outlined, size: 20),
          tooltip: 'Add sub-task',
          onPressed: () => _addSubtodo(notifier, todo.id),
        ),
        IconButton(
          icon: const Icon(Icons.edit_outlined, size: 20),
          tooltip: 'Edit',
          onPressed: () => setState(() => _isEditing = true),
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
          tooltip: 'Delete',
          onPressed: () => notifier.deleteTodoAndChildren(todo.id),
        ),
      ],
    );
  }

  Widget _buildAddSubTaskButton(TodoNotifier notifier, String parentId) {
    return Padding(
        padding: EdgeInsets.only(left: (widget.level + 1) * 16.0, top: 4.0, bottom: 8.0),
        child: Material(
          color: Colors.transparent,
          child: Card(
            child: InkWell(
              onTap: () => _addSubtodo(notifier, parentId),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 16, 12),
                child: Row(
                  children: [
                    const Icon(Icons.add, size: 18, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text('Add sub-task', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
        ),
      
    );
  }
}
