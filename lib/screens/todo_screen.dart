import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_group.dart';
import 'package:todo_app/providers/todo_group_provider.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/providers/ui_state_provider.dart';
import 'package:todo_app/screens/add_edit_todo_item_screen.dart';
import 'package:todo_app/widgets/todo_group_sidebar.dart';
import 'package:todo_app/widgets/todo_list.dart';

class TodoScreen extends ConsumerWidget {
  const TodoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Đọc và theo dõi các trạng thái UI từ provider
    final selectedTabIndex = ref.watch(selectedTabIndexProvider);
    final isSidebarVisible = ref.watch(isSidebarVisibleProvider);
    final isEditable = ref.watch(isEditableProvider);
    final asyncTodoGroups = ref.watch(todoGroupProvider);

    return Scaffold(
      body: asyncTodoGroups.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
        data: (todoGroups) {
          // Các hàm xử lý logic, giờ đây là các hàm cục bộ
          void onAddGroup(TodoGroup newGroup) async {
            //Thêm nhóm, sau đó chọn nhóm vừa thêm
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
            final newCount =
                (ref.read(todoGroupProvider).valueOrNull ?? []).length;
            ref.read(selectedTabIndexProvider.notifier).state = (groupIndex - 1)
                .clamp(0, newCount > 0 ? newCount - 1 : 0);
          }

          void addTodo() async {
            if (todoGroups.isEmpty || selectedTabIndex >= todoGroups.length) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please add a todo group first!')),
              );
              return;
            }
            final String groupId = todoGroups[selectedTabIndex].id;
            // ref.read(todoProvider(groupId).notifier).createTodo();
            final newTodoItem = await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (ctx) => AddEditTodoItemScreen.add(groupId: groupId),
              ),
            );
            if(newTodoItem != null){
              ref.read(todoProvider(groupId).notifier).addTodo(newTodoItem);
            }
          }

          final sidebar = TodoGroupSidebar(
            todoGroup: todoGroups,
            onAddGroup: onAddGroup,
            onDelete: onDeleteGroup,
            onEditGroup: onEditGroup,
          );

          final mainContent = TodoList(
            key: ValueKey(
              todoGroups.isNotEmpty && selectedTabIndex < todoGroups.length
                  ? todoGroups[selectedTabIndex].id
                  : 'empty',
            ),
            isEditable: isEditable,
            groupId: todoGroups[selectedTabIndex].id,
            groupTitle: todoGroups[selectedTabIndex].title,
            onAddTodo: addTodo,
            mobileDrawer: Drawer(child: sidebar),
            isSidebarVisible: isSidebarVisible,
            onToggleSidebar:
                () =>
                    ref.read(isSidebarVisibleProvider.notifier).state =
                        !isSidebarVisible,
          );

          return LayoutBuilder(
            builder: (context, constraints) {
              final bool isMobile = constraints.maxWidth < 768;
              if (isMobile) {
                return mainContent;
              } else {
                return Row(
                  children: [
                    if (isSidebarVisible) SizedBox(width: 250, child: sidebar),
                    if (isSidebarVisible) const VerticalDivider(width: 1),
                    Expanded(child: mainContent),
                  ],
                );
              }
            },
          );
        },
      ),
    );
  }
}
