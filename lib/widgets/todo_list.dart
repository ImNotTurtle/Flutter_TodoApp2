import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/providers/ui_state_provider.dart';
import 'package:todo_app/widgets/todo_tile.dart';

//widget hiển thị nội dung todo theo danh sách
class TodoList extends ConsumerWidget {
  TodoList({
    super.key,
    required this.isEditable,
    this.groupId,
    this.groupTitle,
    required this.onAddTodo,
    this.mobileDrawer,
    required this.isSidebarVisible,
    required this.onToggleSidebar,
  });

  final bool isEditable;
  final String? groupId;
  final String? groupTitle;
  final VoidCallback onAddTodo;
  final Widget? mobileDrawer;
  final bool isSidebarVisible;
  final VoidCallback onToggleSidebar;
  final ScrollController controller = ScrollController();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String title = groupTitle ?? 'Todo App';

    final bool isMobile = MediaQuery.of(context).size.width < 768;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading:
            isMobile
                ? Builder(
                  builder:
                      (context) => IconButton(
                        tooltip: 'Open sidebar',
                        icon: const Icon(Icons.menu),
                        onPressed: () => Scaffold.of(context).openDrawer(),
                      ),
                )
                : IconButton(
                  icon: Icon(isSidebarVisible ? Icons.menu_open : Icons.menu),
                  tooltip: isSidebarVisible ? 'Hide Sidebar' : 'Show Sidebar',
                  onPressed: onToggleSidebar,
                ),
        actions: [
          _buildDiscardButton(ref),
          _buildEditSaveButton(ref),
          const SizedBox(width: 16),
        ],
      ),
      drawer: isMobile ? mobileDrawer : null,
      body: _buildBody(context, ref, groupId),
      floatingActionButton: _buildFloatingActionButton(context),
    );
  }

  Widget _buildEditSaveButton(WidgetRef ref) {
    return Tooltip(
      message: isEditable ? 'Save' : 'Edit',
      child: IconButton(
        icon:
            isEditable
                ? Icon(Icons.check, color: Colors.green)
                : const Icon(Icons.edit),
        onPressed: () => toggleEditSave(ref),
      ),
    );
  }

  void toggleEditSave(WidgetRef ref) {
    final newEditState = !isEditable;

    if (newEditState) {
      // Bắt đầu chỉnh sửa
      if (groupId != null) {
        ref.read(todoProvider(groupId!).notifier).startEdit();
      }
    } else {
      // Lưu thay đổi
      if (groupId != null) {
        Future.wait([ref.read(todoProvider(groupId!).notifier).saveChanges()]);
      }
    }
    ref.read(isEditableProvider.notifier).state = newEditState;
  }

  void discardChanges(WidgetRef ref) {
    if (groupId != null) {
      ref.read(todoProvider(groupId!).notifier).cancelChanges();
    }
    ref.read(isEditableProvider.notifier).state = false;
  }

  Widget _buildDiscardButton(WidgetRef ref) {
    if (!isEditable) return const SizedBox.shrink();
    return Tooltip(
      message: 'Discard changes',
      child: IconButton(
        icon: Icon(Icons.close, color: Theme.of(ref.context).colorScheme.error),
        onPressed: () => discardChanges(ref),
      ),
    );
  }

  Widget? _buildFloatingActionButton(BuildContext context) {
    if (!isEditable) {
      return null;
    }
    return FloatingActionButton.small(
      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
      onPressed: () {
        onAddTodo();
        Future.delayed(const Duration(milliseconds: 50), () {
          controller.animateTo(
            controller.position.maxScrollExtent, // Cuộn đến vị trí cuối cùng
            duration: const Duration(milliseconds: 300), // Thời gian animation
            curve: Curves.easeOut, 
          );
        });
      },
      child: const Icon(Icons.add),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, String? groupId) {
    if (groupId == null) {
      return const Center(child: Text('Please select or create a group.'));
    }

    final asyncTodoItems = ref.watch(todoProvider(groupId));

    return asyncTodoItems.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text('Error: $error')),
      data: (todoItems) {
        return Padding(
          padding: EdgeInsetsGeometry.symmetric(horizontal: 8.0),
          child: ReorderableListView.builder(
            scrollController: controller,
            buildDefaultDragHandles: false,
            itemCount: todoItems.length,
            padding: const EdgeInsets.only(top: 8, bottom: 250, left: 8.0),
            itemBuilder: (ctx, index) {
              final todo = todoItems[index];
              return TodoTile(
                key: ValueKey(todo.id),
                displayIndex: index,
                todoId: todo.id,
                groupId: groupId,
                editable: isEditable,
              );
            },
            onReorder: (oldIndex, newIndex) {
              if (isEditable) {
                ref
                    .read(todoProvider(groupId).notifier)
                    .moveTodo(oldIndex, newIndex);
              }
            },
          ),
        );
      },
    );
  }
}
