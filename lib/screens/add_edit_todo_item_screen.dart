import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/todo_provider.dart';
import 'package:todo_app/widgets/date_time_selector.dart';

class AddEditTodoItemScreen extends ConsumerStatefulWidget {
  final bool isEditing;
  final String? todoId;
  final String groupId;

  // Constructor để thêm mới một TodoItem
  const AddEditTodoItemScreen.add({super.key, required this.groupId})
    : isEditing = false,
      todoId = null;

  // Constructor để chỉnh sửa một TodoItem đã có
  const AddEditTodoItemScreen.edit({
    super.key,
    required this.todoId,
    required this.groupId,
  }) : isEditing = true;

  @override
  ConsumerState<AddEditTodoItemScreen> createState() =>
      _AddEditTodoItemScreenState();
}

class _AddEditTodoItemScreenState extends ConsumerState<AddEditTodoItemScreen> {
  final _formKey = GlobalKey<FormState>();
  late TodoItem _editedTodo;
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();

    if (widget.isEditing) {
      if (widget.todoId == null) {
        throw Exception('Todo id can\'t be null when edit todo');
      }
      final initialTodo = ref
          .read(todoProvider(widget.groupId).notifier)
          .findTodoById(widget.todoId!);

      if (initialTodo == null) {
        throw Exception(
          'Todo with id: ${widget.todoId} can\'t be found to edit',
        );
      }

      // Chế độ Edit: Sao chép item ban đầu để chỉnh sửa
      _editedTodo = initialTodo.copyWith();
    } else {
      // Chế độ Add: Tạo một item mới
      _editedTodo = TodoItem.createDummy(groupId: widget.groupId);
    }
    _titleController = TextEditingController(text: _editedTodo.title);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _saveForm() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final notifier = ref.read(todoProvider(_editedTodo.groupId).notifier);

      if (widget.isEditing) {
        // Cập nhật item đã có
        notifier.updateTodo(
          _editedTodo.id,
          newTitle: _editedTodo.title,
          isCompleted: _editedTodo.isCompleted,
          includeTime: _editedTodo.includeTime,
          newDate: _editedTodo.date,
          newTime: _editedTodo.time,
          rebuild: true,
        );
      } else {
        // Thêm item mới
        // Giả sử bạn có hàm addTodo trong Notifier
        // notifier.addTodo(_editedTodo);
        // Hoặc dùng hàm updateTodo cho item dummy đã tạo
        notifier.addTodo(_editedTodo);
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Task' : 'Add Task'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveForm,
            tooltip: 'Save',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title.';
                  }
                  return null;
                },
                onSaved: (value) {
                  _editedTodo.title = value ?? '';
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Include Time'),
                value: _editedTodo.includeTime,
                onChanged: (newValue) {
                  setState(() {
                    _editedTodo.includeTime = newValue;
                  });
                },
              ),
              if (_editedTodo.includeTime)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: DateTimeSelector(
                    initialTime: _editedTodo.time,
                    initialDate: _editedTodo.date,
                    onTimeSelect: (newTime) {
                      setState(() {
                        _editedTodo.time = newTime;
                      });
                    },
                    onDateSelect: (newDate) {
                      setState(() {
                        _editedTodo.date = newDate;
                      });
                    },
                  ),
                ),
              const SizedBox(height: 16,),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(onPressed: () {
                    Navigator.of(context).pop();
                  }, child: Text('Cancel')),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.onSecondary,
                    ),
                    onPressed: _saveForm,
                    child: Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
