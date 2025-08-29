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
  Timer? _autoScrollTimer;
  final GlobalKey _listViewKey = GlobalKey();
  bool _isDragging = false;

  @override
  void dispose() {
    _scrollController.dispose();
    _autoScrollTimer?.cancel();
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

        return Listener(
          onPointerMove: _handlePointerMove,
          child: ListView.builder(
            key: _listViewKey,
            controller: _scrollController,
            itemCount: rootItems.length + 1,
            // shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            itemBuilder: (ctx, index) {
              if (index == rootItems.length) {
                return const SizedBox(height: 250);
              }
              final todo = rootItems[index];
              return TodoTile(
                key: ValueKey(todo.id),
                todoId: todo.id,
                groupId: widget.groupId,
                isEditable: widget.isEditable,
                onDragEnd: _onDragEnd,
                onDragStarted: _onDragStarted,
              );
            },
          ),
        );
      },
    );
  }

  int? _scrollDirection; // null = stop, true = down, false = up

  // --- LOGIC AUTO-SCROLL ĐÃ ĐƯỢC TÁI CẤU TRÚC ---

  void _handlePointerMove(PointerMoveEvent event) {
    // Chỉ xử lý nếu đang trong quá trình kéo
    if (!_isDragging) return;

    const double edgeSize = 100.0;
    final renderBox =
        _listViewKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final size = renderBox.size;
    final position = renderBox.localToGlobal(Offset.zero);

    final topEdge = position.dy;
    final bottomEdge = topEdge + size.height;
    final pointerPosition = event.position.dy; // Lấy vị trí từ PointerEvent

    // Cập nhật "ý định" cuộn
    if (pointerPosition < topEdge + edgeSize) {
      _scrollDirection = -1;
    } else if (pointerPosition > bottomEdge - edgeSize) {
      _scrollDirection = 1;
    } else {
      _scrollDirection = 0;
    }
    _ensureTimerIsRunning();
  }

  // onDragEnd giờ đây sẽ được gọi bởi Draggable
  void _onDragEnd() {
    _isDragging = false;
    _scrollDirection = 0;
  }

  // onDragStarted sẽ được gọi bởi Draggable
  void _onDragStarted() {
    setState(() {
      _isDragging = true;
    });
  }

  // Hàm này đảm bảo chỉ có 1 timer chạy và thực hiện logic
  void _ensureTimerIsRunning() {
    if (_autoScrollTimer?.isActive ?? false) return;

    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 20), (
      timer,
    ) {
      // Nếu ý định là dừng, hủy timer và thoát
      if (_scrollDirection == 0) {
        timer.cancel();
        _autoScrollTimer = null;
        return;
      }

      const double scrollAmount = 15.0;
      final canScrollUp =
          _scrollController.position.pixels >
          _scrollController.position.minScrollExtent;
      final canScrollDown =
          _scrollController.position.pixels <
          _scrollController.position.maxScrollExtent;

      if (_scrollDirection == 1 && canScrollDown) {
        _scrollController.jumpTo(_scrollController.offset + scrollAmount);
      } else if (_scrollDirection == -1 && canScrollUp) {
        _scrollController.jumpTo(_scrollController.offset - scrollAmount);
      }
    });
  }
}
