import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/UI_factories/todo_tile_ui_factory.dart';
import 'package:todo_app/controllers/todo_tile_controller.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/todo_provider.dart';

enum DropPosition { before, after, on }

class TodoTile extends ConsumerStatefulWidget {
  const TodoTile({
    super.key,
    required this.todoId,
    required this.groupId,
    required this.isEditable,
    required this.indexInList,
    this.level = 0,
  });

  final String todoId;
  final String groupId;
  final bool isEditable;
  final int indexInList;
  final int level;

  @override
  ConsumerState<TodoTile> createState() => _TodoTileState();
}

class _TodoTileState extends ConsumerState<TodoTile> {
  bool _isEditing = false;
  bool _isExpanded = true;
  final _titleController = TextEditingController();
  DropPosition? _dropIndicatorPosition;

  late final TodoTileController _controller;

  @override
  void initState() {
    super.initState();
    // Khởi tạo Controller một lần
    _controller = TodoTileController(
      ref: ref,
      groupId: widget.groupId,
      titleController: _titleController,
      setState: (fn) => setState(fn),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final todo = ref.watch(
      todoProvider(widget.groupId).select((asyncTodos) {
        return asyncTodos.value?.firstWhere(
          (item) => item.id == widget.todoId,
          orElse: () => TodoItem.error,
        );
      }),
    );

    if (todo == null || todo.isError) {
      return const SizedBox.shrink();
    }

    if (!_isEditing && _titleController.text != todo.title) {
      _titleController.text = todo.title;
    }

    if (!widget.isEditable && _isEditing) {
      _isEditing = false;
    }

    final childIds = todo.subTodoIds;
    final hasChildren = childIds.isNotEmpty;

    // Khởi tạo UI Factory trong build để nó luôn có dữ liệu mới nhất
    final uiFactory = TodoTileUIFactory(
      context: context,
      todo: todo,
      isEditable: widget.isEditable,
      isEditing: _isEditing,
      indexInList: widget.indexInList,
      level: widget.level,
      dropIndicatorPosition: _dropIndicatorPosition,
      onSaveChanges: () {
        _controller.saveChanges(todo);
        setState(() {
          _isEditing = false;
        });
      },
      onCancelChanges:
          () => setState(() {
            _isEditing = false;
            _titleController.text = todo.title;
          }),
      onStartEditing: () => setState(() => _isEditing = true),
      onAddSubtodo: () => _controller.addSubtodo(todo.id, _isExpanded),
      onDeleteTodo: () => _controller.deleteTodo(todo.id),
      onToggleComplete: () => _controller.toggleComplete(todo),
    );

    final tileContent = Card(
      margin: EdgeInsets.only(left: widget.level * 16.0, top: 4, bottom: 4),
      color: uiFactory.getBackgroundColor(),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          uiFactory.buildLeading(),
          if (hasChildren)
            uiFactory.buildExpandButton(
              _isExpanded,
              () => setState(() => _isExpanded = !_isExpanded),
            )
          else
            const SizedBox(width: 24),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child:
                  _isEditing
                      ? TextField(
                        controller: _titleController,
                        autofocus: true,
                        maxLines: null,
                        decoration: const InputDecoration.collapsed(
                          hintText: 'Enter title...',
                        ),
                        style: const TextStyle(fontSize: 16),
                        onSubmitted: (_) => _controller.saveChanges(todo),
                      )
                      : GestureDetector(
                        onTap:
                            widget.isEditable
                                ? null
                                : () => _controller.toggleComplete(todo),
                        onDoubleTap:
                            widget.isEditable
                                ? () => setState(() => _isEditing = true)
                                : null,
                        child: Text(
                          todo.title.isEmpty ? '(No title)' : todo.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight:
                                widget.level == 0
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                            decoration:
                                todo.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                            color:
                                todo.isCompleted
                                    ? Colors.grey.shade600
                                    : Theme.of(
                                      context,
                                    ).textTheme.bodyLarge?.color,
                          ),
                        ),
                      ),
            ),
          ),
          uiFactory.buildTrailingActions(),
        ],
      ),
    );

    Widget finalTile =
        widget.isEditable
            ? uiFactory.buildDraggableAndTargetWrapper(
              child: tileContent,
              onAccept: (details) {
                _controller.moveItem(
                  draggedItemId: details.data,
                  targetItemId: widget.todoId,
                  position: _dropIndicatorPosition!,
                );
                setState(() => _dropIndicatorPosition = null);
              },
              onWillAccept: (details) {
                if (details.data == widget.todoId) return false;
                final renderBox = context.findRenderObject() as RenderBox;
                final localPos = renderBox.globalToLocal(details.offset);
                final position =
                    localPos.dy / renderBox.size.height < 0.5
                        ? DropPosition.before
                        : DropPosition.after;
                setState(() => _dropIndicatorPosition = position);
                return true;
              },
              onLeave: (data) => setState(() => _dropIndicatorPosition = null),
            )
            : tileContent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        finalTile,
        if (_isExpanded && hasChildren)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // if (widget.level < 2) ...[
                uiFactory.buildSubTodoList(widget.isEditable, childIds),
                if (widget.isEditable)
                  //add sub button will have the same level as the children todo
                  uiFactory.buildAddSubTaskButton(
                    (widget.level + 1) * 16.0,
                    () {
                      _controller.addSubtodo(todo.id, _isExpanded);
                    },
                  ),
              // ] else ...[
              //   Padding(
              //     padding: EdgeInsets.only(left: (widget.level + 1) * 16.0,),
              //     child: IconButton(onPressed: () {}, icon: Icon(Icons.more_horiz)),
              //   ),
              // ],
            ],
          ),
      ],
    );
  }
}
