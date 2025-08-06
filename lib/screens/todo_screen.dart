import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/providers/todo_group_provider.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/providers/ui_state_provider.dart';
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

    // Lắng nghe sự thay đổi của tab được chọn để thực hiện các side-effect
    ref.listen<int>(selectedTabIndexProvider, (previous, next) {
      final todoGroups = ref.read(todoGroupProvider).valueOrNull ?? [];
      final wasEditable = ref.read(isEditableProvider);

      if (wasEditable && previous != null && previous < todoGroups.length) {
        final previousGroupId = todoGroups[previous].id;
        ref.read(todoProvider(previousGroupId).notifier).cancelChanges();
        ref.read(todoGroupProvider.notifier).cancelChanges();
      }
      // Tự động tắt chế độ edit khi chuyển tab
      ref.read(isEditableProvider.notifier).state = false;
    });

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface.withOpacity(0.95),
      body: asyncTodoGroups.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
        data: (todoGroups) {
          // Các hàm xử lý logic, giờ đây là các hàm cục bộ
          void onDeleteGroup(int groupIndex) {
            if (groupIndex < 0 || groupIndex >= todoGroups.length) return;
            ref.read(todoGroupProvider.notifier).deleteGroup(groupIndex);
            final newCount = (ref.read(todoGroupProvider).valueOrNull ?? []).length;
            ref.read(selectedTabIndexProvider.notifier).state = (groupIndex - 1).clamp(0, newCount > 0 ? newCount - 1 : 0);
          }

          void toggleEditSave() {
            if (todoGroups.isEmpty || selectedTabIndex >= todoGroups.length) return;
            final currentGroupId = todoGroups[selectedTabIndex].id;
            final newEditState = !isEditable;

            if (newEditState) { // Bắt đầu chỉnh sửa
              ref.read(todoProvider(currentGroupId).notifier).startEdit();
              ref.read(todoGroupProvider.notifier).startEdit();
            } else { // Lưu thay đổi
              Future.wait([
                ref.read(todoProvider(currentGroupId).notifier).saveChanges(),
                ref.read(todoGroupProvider.notifier).saveChanges(),
              ]);
            }
            ref.read(isEditableProvider.notifier).state = newEditState;
          }

          void discardChanges() {
            if (todoGroups.isEmpty || selectedTabIndex >= todoGroups.length) return;
            final currentGroupId = todoGroups[selectedTabIndex].id;
            ref.read(todoProvider(currentGroupId).notifier).cancelChanges();
            ref.read(todoGroupProvider.notifier).cancelChanges();
            ref.read(isEditableProvider.notifier).state = false;
          }

          void addTodo() {
            if (todoGroups.isEmpty || selectedTabIndex >= todoGroups.length) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please add a todo group first!')),
              );
              return;
            }
            final String groupId = todoGroups[selectedTabIndex].id;
            ref.read(todoProvider(groupId).notifier).createTodo();
          }

          final sidebar = TodoGroupSidebar(
            todoGroup: todoGroups,
            onDelete: onDeleteGroup,
          );

          final mainContent = TodoList(
            key: ValueKey(todoGroups.isNotEmpty && selectedTabIndex < todoGroups.length ? todoGroups[selectedTabIndex].id : 'empty'),
            isEditable: isEditable,
            todoGroups: todoGroups,
            selectedTabIndex: selectedTabIndex,
            onAddTodo: addTodo,
            onDiscard: discardChanges,
            onToggleEditSave: toggleEditSave,
            mobileDrawer: Drawer(child: sidebar),
            isSidebarVisible: isSidebarVisible,
            onToggleSidebar: () => ref.read(isSidebarVisibleProvider.notifier).state = !isSidebarVisible,
          );

          return LayoutBuilder(
            builder: (context, constraints) {
              final bool isMobile = constraints.maxWidth < 768;
              if (isMobile) {
                return mainContent;
              } else {
                return Row(
                  children: [
                    if (isSidebarVisible)
                      SizedBox(width: 250, child: sidebar),
                    if (isSidebarVisible)
                      const VerticalDivider(width: 1),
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
