import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/widgets/todo_tile.dart';

class TodoTileUIFactory {
  final BuildContext context;
  final TodoItem todo;
  final bool isEditable;
  final bool isEditing;
  final int indexInList;
  final int level;
  final DropPosition? dropIndicatorPosition;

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
    required this.indexInList,
    required this.level,
    required this.dropIndicatorPosition,
    required this.onSaveChanges,
    required this.onCancelChanges,
    required this.onStartEditing,
    required this.onAddSubtodo,
    required this.onDeleteTodo,
    required this.onToggleComplete,
  });

  ThemeData get _theme => Theme.of(context);

  // Color getBackgroundColor() {
  //   switch (level) {
  //     case 0:
  //       return _theme.colorScheme.primaryContainer;
  //     case 1:
  //       return _theme.colorScheme.secondaryContainer;
  //     default:
  //       return _theme.colorScheme.surfaceBright;
  //   }
  // }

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
    return SizedBox(
      width: 42,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isEditable) ...[
            const Icon(Icons.drag_handle, size: 20, color: Colors.grey),
            const SizedBox(width: 6),
          ] else ...[
            const SizedBox(width: 12),
          ],

          Text(
            '${indexInList + 1}',
            style: TextStyle(
              color:
                  todo.isCompleted
                      ? Colors.grey.shade600
                      : Theme.of(context).textTheme.bodyLarge?.color,
              fontSize: 12,
            ),
          ),
        ],
      ),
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
    return DottedBorder(
      options: RoundedRectDottedBorderOptions(
        radius: const Radius.circular(8),
        color: _theme.colorScheme.inversePrimary, // Màu viền
        strokeWidth: 2,
        dashPattern: const [8, 6], // Kiểu đứt nét [nét liền, khoảng trống]
      ),

      child: Container(
        height: 20,
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: _theme.tabBarTheme.indicatorColor,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget buildSubTodoList(bool isEditable, List<String> childIds) {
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
          indexInList: index,
          level: level + 1,
        );
      },
    );
  }

  Widget buildExpandButton(bool isExpanded, void Function() onPress) {
    return SizedBox(
      width: 24,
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
    return DragTarget<String>(
      builder: (context, candidateData, rejectedData) {
        return Column(
          children: [
            if (dropIndicatorPosition == DropPosition.before)
              _buildDropIndicator(),
            // Draggable không tự kích hoạt, nó đợi listener
            Draggable<String>(
              data: todo.id,
              feedback: Material(
                elevation: 4.0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7,
                  ),
                  child: child,
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.5, child: child),
              child: child,
            ),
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

  Widget buildAddSubTaskButton(double levelPadding, void Function() onPress) {
    return Padding(
      padding: EdgeInsets.fromLTRB(levelPadding, 4.0, 4.0, 4.0),
      child: Card(child: IconButton(onPressed: onPress, icon: Icon(Icons.add))),
    );
  }
}
