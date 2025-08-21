import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_group.dart';
import 'package:todo_app/providers/ui_state_provider.dart';
import 'package:todo_app/widgets/dialogs/todo_group_dialog.dart';

class TodoGroupSidebar extends ConsumerWidget {
  final void Function(TodoGroup group) onAddGroup;
  final void Function(TodoGroup group) onEditGroup;
  final void Function(int todoGroupIndex) onDelete;
  final List<TodoGroup> todoGroup;

  const TodoGroupSidebar({
    super.key,
    required this.onAddGroup,
    required this.todoGroup,
    required this.onEditGroup,
    required this.onDelete,
  });

  void _editTodoGroup(BuildContext context, WidgetRef ref, int index) async {
    final response = await showDialog<TodoGroupResponse>(
      context: context,
      builder: (ctx) => TodoGroupDialog(initialTitle: todoGroup[index].title),
    );
    if (response != null && response.title.isNotEmpty) {
      final editedGroup = todoGroup[index].copyWith(title: response.title);
      onEditGroup(editedGroup);
    }
  }

  void _createTodoGroup(BuildContext context, WidgetRef ref) async {
    final response = await showDialog<TodoGroupResponse>(
      context: context,
      builder: (ctx) => const TodoGroupDialog(),
    );
    if (response != null && response.title.isNotEmpty) {
      final newGroup = TodoGroup(title: response.title);
      onAddGroup(newGroup);
    }
  }

  void _deleteTodoGroup(BuildContext context, int todoGroupIndex) async {
    final result = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text("Confirm Delete"),
            content: const Text("This action cannot be undone."),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text("No"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text("Yes"),
              ),
            ],
          ),
    );

    if (result == true) {
      onDelete(todoGroupIndex);
    }
  }

  void _showMenu(
    BuildContext context,
    WidgetRef ref,
    Offset globalPosition,
    int todoIndex,
  ) {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          onTap: () => _editTodoGroup(context, ref, todoIndex),
          child: const Text('Edit'),
        ),
        PopupMenuItem(
          onTap: () => _deleteTodoGroup(context, todoIndex),
          child: const Text('Delete'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    // Đọc trạng thái từ provider
    final selectedIndex = ref.watch(selectedTabIndexProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: todoGroup.length + 1,
            itemBuilder: (ctx, index) {
              if (index < todoGroup.length) {
                final group = todoGroup[index];
                final isSelected = selectedIndex == index;
                return GestureDetector(
                  onLongPressStart: (details) {
                    _showMenu(context, ref, details.globalPosition, index);
                  },
                  child: ListTile(
                    title: Text(
                      group.title,
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color:
                            Theme.of(context).colorScheme.onSecondaryContainer,
                      ),
                    ),
                    selected: isSelected,
                    selectedTileColor: colorScheme.secondaryContainer,
                    onTap: () {
                      // Cập nhật trực tiếp provider
                      ref.read(selectedTabIndexProvider.notifier).state = index;
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                );
              } else {
                //widget cuối cùng là 1 nút add
                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Card(
                    elevation: 3,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primaryContainer,
                      ),
                      onPressed: () => _createTodoGroup(context, ref),
                      child: Icon(Icons.add, color: colorScheme.primary),
                    ),
                  ),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}
