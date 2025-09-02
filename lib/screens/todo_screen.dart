// todo_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_group.dart';
import 'package:todo_app/providers/todo_group_provider.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/providers/ui_state_provider.dart';
import 'package:todo_app/widgets/sync_status_bar.dart';
import 'package:todo_app/widgets/todo_group_sidebar.dart';
import 'package:todo_app/widgets/todo_list.dart';

class TodoScreen extends ConsumerWidget {
  const TodoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTabIndex = ref.watch(selectedTabIndexProvider);
    final isSidebarVisible = ref.watch(isSidebarVisibleProvider);
    final isEditable = ref.watch(isEditableProvider);
    final asyncTodoGroups = ref.watch(todoGroupProvider);
    final bool isMobile = MediaQuery.of(context).size.width < 768;

    return asyncTodoGroups.when(
      loading:
          () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
      error:
          (error, stack) =>
              Scaffold(body: Center(child: Text('Error: $error'))),
      data: (todoGroups) {
        if (todoGroups.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Todo App')),
            body: const Center(child: Text('Hãy tạo một nhóm mới để bắt đầu!')),
            // Vẫn cần sidebar để có thể tạo nhóm đầu tiên
            drawer:
                isMobile ? Drawer(child: _buildSidebar(ref, todoGroups)) : null,
          );
        }

        // Xác định group đang được chọn
        final selectedGroup = todoGroups[selectedTabIndex];

        return Scaffold(
          appBar: AppBar(
            title: Text(selectedGroup.title),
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
                      icon: Icon(
                        isSidebarVisible ? Icons.menu_open : Icons.menu,
                      ),
                      tooltip:
                          isSidebarVisible ? 'Hide Sidebar' : 'Show Sidebar',
                      onPressed:
                          () =>
                              ref
                                  .read(isSidebarVisibleProvider.notifier)
                                  .state = !isSidebarVisible,
                    ),
            actions: [
              _buildDiscardButton(ref, selectedGroup.id, isEditable),
              _buildEditSaveButton(ref, selectedGroup.id, isEditable),
              const SizedBox(width: 16),
            ],
          ),
          drawer:
              isMobile ? Drawer(child: _buildSidebar(ref, todoGroups)) : null,
          body: Stack(
            children: [
              Row(
                children: [
                  if (!isMobile && isSidebarVisible)
                    SizedBox(width: 250, child: _buildSidebar(ref, todoGroups)),
                  if (!isMobile && isSidebarVisible)
                    const VerticalDivider(width: 1),
                  // Truyền groupId xuống cho TodoList
                  Expanded(
                    child: TodoList(
                      key: ValueKey(selectedGroup.id),
                      groupId: selectedGroup.id,
                      isEditable: isEditable,
                    ),
                  ),
                ],
              ),
              Positioned(bottom: 0, left: 0, right: 0, child: SyncStatusBar()),
            ],
          ),
          floatingActionButton: _buildFloatingActionButton(
            context,
            ref,
            selectedGroup.id,
            isEditable,
          ),
        );
      },
    );
  }

  // --- CÁC WIDGET VÀ LOGIC ĐƯỢC CHUYỂN TỪ TODOLIST SANG ĐÂY ---

  Widget _buildSidebar(WidgetRef ref, List<TodoGroup> todoGroups) {
    void onAddGroup(TodoGroup newGroup) async {
      final newGroupIndex = await ref
          .read(todoGroupProvider.notifier)
          .createGroup(newGroup);
      ref.read(selectedTabIndexProvider.notifier).state = newGroupIndex;
    }

    void onEditGroup(TodoGroup editedGroup) {
      ref.read(todoGroupProvider.notifier).updateGroup(editedGroup);
    }

    void onDeleteGroup(int groupIndex) {
      if (groupIndex < 0 || groupIndex >= todoGroups.length) return;
      final groupId = todoGroups[groupIndex].id;
      ref.read(todoGroupProvider.notifier).deleteGroup(groupId);
      final newCount = (ref.read(todoGroupProvider).valueOrNull ?? []).length;
      ref.read(selectedTabIndexProvider.notifier).state = (groupIndex - 1)
          .clamp(0, newCount > 0 ? newCount - 1 : 0);
      ref.read(todoProvider(groupId).notifier).deleteAllTodos();
    }

    return TodoGroupSidebar(
      todoGroup: todoGroups,
      onAddGroup: onAddGroup,
      onDelete: onDeleteGroup,
      onEditGroup: onEditGroup,
    );
  }

  Widget _buildEditSaveButton(WidgetRef ref, String groupId, bool isEditable) {
    return Tooltip(
      message: isEditable ? 'Save' : 'Edit',
      child: IconButton(
        icon:
            isEditable
                ? const Icon(Icons.check, color: Colors.green)
                : const Icon(Icons.edit),
        onPressed: () {
          final newEditState = !isEditable;
          if (newEditState) {
            ref.read(todoProvider(groupId).notifier).startEdit();
          } else {
            Future.wait([
              ref.read(todoProvider(groupId).notifier).saveChanges(),
            ]);
          }
          ref.read(isEditableProvider.notifier).state = newEditState;
        },
      ),
    );
  }

  Widget _buildDiscardButton(WidgetRef ref, String groupId, bool isEditable) {
    if (!isEditable) return const SizedBox.shrink();
    return Tooltip(
      message: 'Discard changes',
      child: IconButton(
        icon: Icon(Icons.close, color: Theme.of(ref.context).colorScheme.error),
        onPressed: () {
          ref.read(todoProvider(groupId).notifier).cancelChanges();
          ref.read(isEditableProvider.notifier).state = false;
        },
      ),
    );
  }

  Widget? _buildFloatingActionButton(
    BuildContext context,
    WidgetRef ref,
    String groupId,
    bool isEditable,
  ) {
    if (!isEditable) return null;
    return FloatingActionButton.small(
      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
      onPressed: () {
        ref
            .read(todoProvider(groupId).notifier)
            .addTodo(title: '', parentId: null);
      },
      child: const Icon(Icons.add),
    );
  }
}
