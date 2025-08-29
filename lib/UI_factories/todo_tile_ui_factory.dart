import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/widgets/todo_tile.dart';

class TodoTileUIFactory {
  final BuildContext context;
  final TodoItem todo;
  final bool isEditable;
  final bool isEditing;
  final int level;
  final DropPosition? dropIndicatorPosition;
  final VoidCallback? onDragStarted;
  final Function(DragUpdateDetails)? onDragUpdate;
  final Function()? onDragEnd;

  final VoidCallback onSaveChanges;
  final VoidCallback onCancelChanges;
  final VoidCallback onStartEditing;
  final VoidCallback onAddSubtodo;
  final VoidCallback onDeleteTodo;
  final VoidCallback onToggleComplete;

  TodoTileUIFactory({
    required this.context,
    required this.todo,
    required this.isEditable,
    required this.isEditing,
    required this.level,
    required this.dropIndicatorPosition,
    required this.onSaveChanges,
    required this.onCancelChanges,
    required this.onStartEditing,
    required this.onAddSubtodo,
    required this.onDeleteTodo,
    required this.onToggleComplete,
    this.onDragStarted,
    this.onDragUpdate,
    this.onDragEnd,
  });

  ThemeData get _theme => Theme.of(context);

  double calcLevelPadding(int level) => level * 24.0;

  Color getBackgroundColor() {
    // 1. Lấy màu gốc từ theme.
    final rootColor = _theme.colorScheme.primaryContainer;

    // 2. Nếu là cấp 0, trả về màu gốc.
    if (level == 0) {
      return rootColor;
    }

    // 3. Chuyển đổi màu gốc sang không gian màu HSL.
    final hslColor = HSLColor.fromColor(rootColor);

    // 4. Xác định MỨC ĐỘ TĂNG SÁNG cho mỗi cấp.
    // Ở đây, mỗi cấp con sẽ sáng hơn 4%.
    const double lightnessStep = 0.04;

    // 5. TÍNH TOÁN ĐỘ SÁNG MỚI BẰNG PHÉP CỘNG.
    final newLightness = (hslColor.lightness + level * lightnessStep).clamp(
      0.0,
      1.0,
    );

    // 6. Tạo màu HSL mới với độ sáng đã điều chỉnh và chuyển về màu RGB.
    return hslColor.withLightness(newLightness).toColor();
  }

  Widget buildLeading() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isEditable) ...[
          Padding(
            padding: const EdgeInsets.only(left: 10.0),
            child: const Icon(Icons.drag_handle, size: 16, color: Colors.grey),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(left: 10.0),
            child: Text(
              '${todo.orderIndex + 1}',
              style: TextStyle(
                color:
                    todo.isCompleted
                        ? Colors.grey.shade600
                        : Theme.of(context).textTheme.bodyLarge?.color,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget buildTrailingActions() {
    if (!isEditable) {
      return Checkbox(
        value: todo.isCompleted,
        onChanged: (val) => onToggleComplete(),
      );
    }
    if (isEditing) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.check, color: Colors.green),
            onPressed: onSaveChanges,
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.red),
            onPressed: onCancelChanges,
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
          onPressed: onAddSubtodo,
        ),
        IconButton(
          icon: const Icon(Icons.edit_outlined, size: 20),
          tooltip: 'Edit',
          onPressed: onStartEditing,
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
          tooltip: 'Delete',
          onPressed: onDeleteTodo,
        ),
      ],
    );
  }

  Widget _buildDropIndicator() {
    return Padding(
      padding: EdgeInsets.only(left: calcLevelPadding(level)),
      child: DottedBorder(
        options: RoundedRectDottedBorderOptions(
          radius: const Radius.circular(8),
          color: _theme.colorScheme.inversePrimary, // Màu viền
          strokeWidth: 2,
          dashPattern: const [8, 6], // Kiểu đứt nét [nét liền, khoảng trống]
        ),
        child: Container(
          height: 25,
          margin: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: _theme.tabBarTheme.indicatorColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

  Widget buildTitle(
    FocusNode focusNode,
    TextEditingController titleController, {
    required void Function() onSubmitted,
    required void Function() onTap,
    required void Function() onDoubleTap,
  }) {
    return isEditing
        ? TextField(
          focusNode: focusNode,
          controller: titleController,
          autofocus: true,
          maxLines: null,
          decoration: InputDecoration(
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
                width: 2.0,
              ),
            ),
            border: OutlineInputBorder(),
            hintText: 'Enter title...',
          ),
          style: const TextStyle(fontSize: 16),
          onSubmitted: (_) {
            onSubmitted();
          },
        )
        : GestureDetector(
          onTap: isEditable ? null : onTap,
          onDoubleTap: isEditable ? onDoubleTap : null,
          child: Text(
            todo.title.isEmpty ? '(No title)' : todo.title,
            style: TextStyle(
              fontSize: 16,
              decoration: todo.isCompleted ? TextDecoration.lineThrough : null,
              color:
                  todo.isCompleted
                      ? Colors.grey.shade600
                      : Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
        );
  }

  Widget buildSubTodoList(List<String> childIds) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: childIds.length,
      itemBuilder: (context, index) {
        final childId = childIds[index];
        return TodoTile(
          key: ValueKey(childId),
          todoId: childId,
          groupId: todo.groupId,
          isEditable: isEditable,
          level: level + 1,
          onDragUpdate: onDragUpdate,
          onDragEnd: onDragEnd,
        );
      },
    );
  }

  Widget buildExpandButton(bool isExpanded, void Function() onPress) {
    return SizedBox(
      width: 20,
      height: 20,
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(
          isExpanded ? Icons.expand_more : Icons.chevron_right,
          size: 20,
        ),
        onPressed: onPress,
      ),
    );
  }

  Widget buildDraggableAndTargetWrapper({
    required Widget child,
    required Function(DragTargetDetails<String>) onAccept,
    required bool Function(DragTargetDetails<String>) onWillAccept,
    required Function(String?) onLeave,
  }) {
    // Thêm một lớp bọc để vẽ viền highlight khi thả "on"
    Widget tileWithHighlight = Container(
      decoration: BoxDecoration(
        // Nếu vị trí thả là "on", hiển thị viền highlight
        border:
            dropIndicatorPosition == DropPosition.on
                ? Border.all(color: Colors.blue, width: 2)
                : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );

    return DragTarget<String>(
      builder: (context, candidateData, rejectedData) {
        return Column(
          children: [
            // Hiển thị preview "thả ở trên"
            if (dropIndicatorPosition == DropPosition.before)
              _buildDropIndicator(),

            Draggable<String>(
              data: todo.id,
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: Material(
                elevation: 4.0,
                color: Colors.transparent,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7,
                  ),
                  child: child,
                ),
              ),
              onDragStarted: onDragStarted,
              onDragEnd: (_) {
                onDragEnd?.call();
              },
              childWhenDragging: Opacity(opacity: 0.5, child: child),
              // Hiển thị tile đã được bọc highlight
              child: tileWithHighlight,
            ),

            // Hiển thị preview "thả ở dưới"
            if (dropIndicatorPosition == DropPosition.after)
              _buildDropIndicator(),
          ],
        );
      },
      onWillAcceptWithDetails: onWillAccept,
      onAcceptWithDetails: onAccept,
      onLeave: onLeave,
    );
  }

  Widget buildAddSubTaskButton(int level, void Function() onPress) {
    final foregroundColor = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: EdgeInsets.fromLTRB(calcLevelPadding(level), 4.0, 4.0, 4.0),
      child: SizedBox(
        height: 40,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: foregroundColor.withValues(alpha: 0.5)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4.0),
            ),
          ),
          onPressed: onPress,
          child: Icon(Icons.add, size: 24, color: foregroundColor),
        ),
      ),
    );
  }
}
