// todo_list.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/widgets/todo_tile.dart';

class TodoList extends ConsumerStatefulWidget {
  const TodoList({
    super.key,
    required this.groupId,
    required this.isEditable,
  });

  final String groupId;
  final bool isEditable;
  
  @override
  ConsumerState<TodoList> createState() => _TodoListState();
}

class _TodoListState extends ConsumerState<TodoList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncTodoItems = ref.watch(todoProvider(widget.groupId));

    return asyncTodoItems.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text('Error: $error')),
      data: (flatList) {
        final List<TodoItem> rootItems = flatList.where((item) => item.parentId == null).toList();
        
        if (rootItems.isEmpty && widget.isEditable) {
           return const Center(child: Text('No todos yet. Add one!'));
        }
        if (rootItems.isEmpty && !widget.isEditable) {
           return const Center(child: Text('This list is empty.'));
        }

        return ListView.builder(
          controller: _scrollController,
          itemCount: rootItems.length,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 250),
          itemBuilder: (ctx, index) {
            final todo = rootItems[index];
            return TodoTile(
              key: ValueKey(todo.id),
              todoId: todo.id,
              groupId: widget.groupId,
              isEditable: widget.isEditable,
            );
          },
        );
      },
    );
  }
}