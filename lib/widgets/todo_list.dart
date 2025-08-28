// todo_list.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/widgets/todo_tile.dart';

class TodoList extends ConsumerStatefulWidget {
  const TodoList({super.key, required this.groupId, required this.isEditable});

  final String groupId;
  final bool isEditable;

  @override
  ConsumerState<TodoList> createState() => _TodoListState();
}

class _TodoListState extends ConsumerState<TodoList> {
  final ScrollController _scrollController = ScrollController();
  Timer? _dragScrollTimer;
  final GlobalKey _listViewKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    _dragScrollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncTodoItems = ref.watch(todoProvider(widget.groupId));

    return asyncTodoItems.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text('Error: $error')),
      data: (flatList) {
        final List<TodoItem> rootItems =
            flatList.where((item) => item.parentId == null).toList();

        if (rootItems.isEmpty && widget.isEditable) {
          return const Center(child: Text('No todos yet. Add one!'));
        }
        if (rootItems.isEmpty && !widget.isEditable) {
          return const Center(child: Text('This list is empty.'));
        }

        return ListView.builder(
          key: _listViewKey,
          controller: _scrollController,
          itemCount: rootItems.length + 1,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          itemBuilder: (ctx, index) {
            if (index == rootItems.length) {
              return const SizedBox(height: 120);
            }
            final todo = rootItems[index];
            return TodoTile(
              key: ValueKey(todo.id),
              todoId: todo.id,
              groupId: widget.groupId,
              isEditable: widget.isEditable,
              onDragUpdate: _handleDragUpdate,
              onDragEnd: _stopScrolling,
            );
          },
        );
      },
    );
  }

  // Trong file todo_list.dart -> class _TodoListState
  // PHIÊN BẢN CUỐI CÙNG CHO HÀM _handleDragUpdate
  void _handleDragUpdate(DragUpdateDetails details) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      const double edgeSize = 100.0;

      // Kiểm tra phòng thủ: chỉ chạy khi có thông tin layout hợp lệ
      final renderBox =
          _listViewKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox == null || !renderBox.hasSize) {
        return;
      }

      final size = renderBox.size;
      final position = renderBox.localToGlobal(Offset.zero);

      final topEdge = position.dy;
      final bottomEdge = topEdge + size.height;
      final fingerPosition = details.globalPosition.dy;

      // Kiểm tra xem có thể cuộn lên được không TRƯỚC KHI bắt đầu
      if (fingerPosition < topEdge + edgeSize &&
          _scrollController.position.pixels >
              _scrollController.position.minScrollExtent) {
        _startScrolling(isDown: false);
        print('scroll up');
      }
      // Kiểm tra xem có thể cuộn xuống được không TRƯỚC KHI bắt đầu
      else if (fingerPosition > bottomEdge - edgeSize &&
          _scrollController.position.pixels <
              _scrollController.position.maxScrollExtent) {
        _startScrolling(isDown: true);
        print('scroll down');
      }
      // Nếu không nằm trong vùng nóng hoặc đã chạm giới hạn, dừng lại
      else {
        _stopScrolling();
      }
    });
  }

  void _startScrolling({required bool isDown}) {
    if (_dragScrollTimer?.isActive ?? false) return;

    const double scrollAmount = 15.0;

    _dragScrollTimer = Timer.periodic(const Duration(milliseconds: 20), (
      timer,
    ) {
      double newOffset;
      if (isDown) {
        if (_scrollController.offset >=
            _scrollController.position.maxScrollExtent) {
          _stopScrolling();
          return;
        }
        newOffset = (_scrollController.offset + scrollAmount).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
      } else {
        if (_scrollController.offset <=
            _scrollController.position.minScrollExtent) {
          _stopScrolling();
          return;
        }
        newOffset = (_scrollController.offset - scrollAmount).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
      }

      _scrollController.jumpTo(newOffset);
    });
  }

  void _stopScrolling() {
    // print('stop scroll');
    _dragScrollTimer?.cancel();
    _dragScrollTimer = null;
  }
}
