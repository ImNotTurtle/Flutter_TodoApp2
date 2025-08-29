import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/UI_factories/todo_tile_ui_factory.dart';
import 'package:todo_app/controllers/todo_tile_controller.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/providers/ui_state_provider.dart';

enum DropPosition { before, after, on }

class TodoTile extends ConsumerStatefulWidget {
  final String todoId;
  final String groupId;
  final bool isEditable;
  final int level;
  final VoidCallback? onDragStarted;
  final Function(DragUpdateDetails)? onDragUpdate;
  final Function()? onDragEnd;

  const TodoTile({
    super.key,
    required this.todoId,
    required this.groupId,
    required this.isEditable,
    this.level = 0,
    this.onDragStarted,
    this.onDragUpdate,
    this.onDragEnd,
  });

  @override
  ConsumerState<TodoTile> createState() => _TodoTileState();
}

class _TodoTileState extends ConsumerState<TodoTile> {
  bool _isEditing = false;
  final _titleController = TextEditingController();
  DropPosition? _dropIndicatorPosition;
  final _focusNode = FocusNode();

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
    _focusNode.dispose();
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
    final expandedIds = ref.watch(expandedTodosProvider);
    final isExpanded = expandedIds.contains(todo.id);

    //Update controller text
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
      onAddSubtodo: () => _controller.addSubtodo(todo.id, isExpanded),
      onDeleteTodo: () => _controller.deleteTodo(todo.id),
      onToggleComplete: () => _controller.toggleComplete(todo),
      onDragStarted: widget.onDragStarted,
      onDragUpdate: widget.onDragUpdate,
      onDragEnd: widget.onDragEnd
    );

    final tileContent = Card(
      margin: EdgeInsets.only(
        left: uiFactory.calcLevelPadding(widget.level),
        top: 4,
        bottom: 4,
      ),
      color: uiFactory.getBackgroundColor(),
      child: Row(
        children: [
          uiFactory.buildLeading(),
          if (hasChildren)
            Padding(
              padding: EdgeInsets.only(left: 4.0),
              child: uiFactory.buildExpandButton(isExpanded, () {
                _controller.toggleExpand(todo.id, isExpanded);
              }),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8.0, 2.0, 0, 2.0),
              child: uiFactory.buildTitle(
                _focusNode,
                _titleController,
                onSubmitted: () {
                  _controller.saveChanges(todo);
                },
                onTap: () {
                  _controller.toggleExpand(todo.id, isExpanded);
                },
                onDoubleTap: () {
                  setState(() => _isEditing = true);
                },
              ),
            ),
          ),
          uiFactory.buildTrailingActions(),
        ],
      ),
    );

    //Decide whether to wrap draggable around the tile or not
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
        if (isExpanded && hasChildren)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              uiFactory.buildSubTodoList(childIds),
              if (widget.isEditable)
                //add sub button will have the same level as the children todo
                uiFactory.buildAddSubTaskButton(widget.level + 1, () {
                  _controller.addSubtodo(todo.id, isExpanded);
                }),
            ],
          ),
      ],
    );
  }
}
