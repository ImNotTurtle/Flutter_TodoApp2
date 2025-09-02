import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/providers/ui_state_provider.dart';
import 'package:todo_app/services/supabase_service.dart';
import 'package:todo_app/services/sync_state_service.dart';
import 'package:todo_app/widgets/todo_tile.dart';

class TodoNotifier extends FamilyAsyncNotifier<List<TodoItem>, String> {
  // Lưu trữ trạng thái ban đầu để có thể hoàn tác
  List<TodoItem> _initialItems = [];

  @override
  Future<List<TodoItem>> build(String groupId) async {
    final supabaseService = ref.read(supabaseServiceProvider);
    final flatList = await supabaseService.getTodoItemsForGroup(groupId);

    if (flatList.isEmpty) {
      _initialItems = [];
      return [];
    }

    // --- BƯỚC 1: Tạo một map để nhóm tất cả các con theo parentId ---
    // Key: parentId, Value: List<TodoItem> (danh sách các con)
    final Map<String, List<TodoItem>> childrenMap = {};
    for (final item in flatList) {
      if (item.parentId != null) {
        // putIfAbsent sẽ tạo list mới nếu chưa có, ngược lại trả về list đã có
        childrenMap.putIfAbsent(item.parentId!, () => []).add(item);
      }
    }

    // --- BƯỚC 2: Sắp xếp từng danh sách con trong childrenMap MỘT LẦN DUY NHẤT ---
    // Ở đây, chúng ta sắp xếp các đối tượng TodoItem dựa trên thuộc tính orderIndex
    childrenMap.forEach((parentId, childrenList) {
      childrenList.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    });

    // --- BƯỚC 3: Tạo danh sách cuối cùng với các con đã được sắp xếp ---
    final List<TodoItem> processedItems =
        flatList.map((item) {
          // Lấy danh sách con đã được sắp xếp từ childrenMap
          final sortedChildren = childrenMap[item.id] ?? [];

          // Chỉ lấy ra ID của các con theo đúng thứ tự
          final sortedChildrenIds =
              sortedChildren.map((child) => child.id).toList();

          // Trả về một bản sao của item với subTodoIds đã được cập nhật đúng thứ tự
          return item.copyWith(subTodoIds: sortedChildrenIds);
        }).toList();

    // (Tùy chọn) Sắp xếp lại danh sách cấp cao nhất
    processedItems.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    _initialItems = processedItems.map((item) => item.copyWith()).toList();
    return processedItems;
  }

  /// Thêm một todo mới (gốc hoặc con) vào danh sách
  void addTodo({required String title, String? parentId}) {
    final currentList = state.valueOrNull ?? [];

    final orderIndex =
        parentId == null
            ? currentList.where((item) => item.parentId == null).length
            : currentList.where((item) => item.parentId == parentId).length;

    final newTodo = TodoItem(
      groupId: arg,
      title: title,
      parentId: parentId,
      orderIndex: orderIndex,
    );

    // Thêm item mới vào state
    final newList = [...currentList, newTodo];

    // Xử lý lại quan hệ cha-con ngay sau khi thêm
    if (parentId != null) {
      final parentIndex = newList.indexWhere((item) => item.id == parentId);
      if (parentIndex != -1) {
        final parent = newList[parentIndex];
        final updatedParent = parent.copyWith(
          subTodoIds: [...parent.subTodoIds, newTodo.id],
        );
        newList[parentIndex] = updatedParent;
      }
    }

    state = AsyncData(newList);
  }

  /// Cập nhật một todo item đã có
  void updateTodo(TodoItem updatedItem) {
    final currentList = state.valueOrNull ?? [];
    if (currentList.isEmpty) return;

    final index = currentList.indexWhere((item) => item.id == updatedItem.id);
    if (index != -1) {
      final newList = List<TodoItem>.from(currentList);
      newList[index] = updatedItem;
      state = AsyncData(newList);
    }
  }

  // Bên trong class TodoNotifier

  Future<void> updateTodoCompletion(String todoId, bool isCompleted) async {
    final supabaseService = ref.read(supabaseServiceProvider);
    final currentList = state.valueOrNull;
    if (currentList == null) return;

    final index = currentList.indexWhere((item) => item.id == todoId);
    if (index == -1) return;

    // BƯỚC 1: CẬP NHẬT GIAO DIỆN NGAY LẬP TỨC (OPTIMISTIC UPDATE)
    final originalList = List<TodoItem>.from(currentList);
    final optimisticList = List<TodoItem>.from(currentList);
    final itemToUpdate = optimisticList[index];
    final updatedItem = itemToUpdate.copyWith(isCompleted: isCompleted);
    optimisticList[index] = updatedItem;

    state = AsyncData(optimisticList);

    // BƯỚC 2: ĐỒNG BỘ VỚI SUPABASE TRONG NỀN
    SyncStatusService.instance.startSync();
    try {
      await supabaseService.upsertTodoItem(updatedItem);
      SyncStatusService.instance.setSuccess(message: 'Cập nhật trạng thái todo thành công');
    } catch (e, stackTrace) {
      // BƯỚC 3: KHÔI PHỤC LẠI STATE CŨ NẾU THẤT BẠI (ROLLBACK)

      // SỬA LỖI Ở DÒNG NÀY
      state = AsyncValue<List<TodoItem>>.error(
        e,
        stackTrace,
      ).copyWithPrevious(AsyncData(originalList));
      SyncStatusService.instance.setError(message: 'Cập nhật trạng thái todo thất bại.');
    }
  }

  void deleteTodoAndChildren(String todoId) {
    List<TodoItem>? currentList = state.valueOrNull;
    if (currentList == null || currentList.isEmpty) {
      return;
    }

    // --- Tìm item gốc cần xóa để lấy parentId và orderIndex CŨ ---
    final itemToDelete = currentList.firstWhere(
      (item) => item.id == todoId,
      orElse: () => TodoItem.error,
    );
    if (itemToDelete.isError) {
      return;
    }
    final itemId = itemToDelete.id;

    final parentId = itemToDelete.parentId;
    final siblingIds = findChildrenTodoById(parentId);
    final childrenIds = itemToDelete.subTodoIds;

    // --- Đánh dấu lại các todo cùng cấp với todo cần xoá (chỉ đánh lại những todo có order index lớn hơn so với item cần xoá) ---
    if (siblingIds != null) {
      currentList =
          currentList.map((item) {
            if (siblingIds.contains(item.id) &&
                item.orderIndex > itemToDelete.orderIndex) {
              return item.copyWith(orderIndex: item.orderIndex - 1);
            }
            return item;
          }).toList();
    }

    final idsToDelete = [...childrenIds, itemId];

    // --- Xoá tất cả todo con và chính todo cần xoá ---
    currentList =
        currentList.where((item) => !idsToDelete.contains(item.id)).toList();

    ref
        .read(expandedTodosProvider.notifier)
        .update((state) => state..removeAll(idsToDelete));

    state = AsyncData(currentList);
  }

  // Hàm được gọi khi xoá 1 group
  void deleteAllTodos() async {
    // Lấy danh sách hiện tại và service
    final currentList = state.valueOrNull;
    final supabaseService = ref.read(supabaseServiceProvider);

    // Nếu không có gì để xóa, thoát sớm
    if (currentList == null || currentList.isEmpty) {
      return;
    }

    // --- BƯỚC 1: CẬP NHẬT GIAO DIỆN NGAY LẬP TỨC (OPTIMISTIC UPDATE) ---

    // 1a. Lưu lại state gốc để có thể rollback
    final originalList = List<TodoItem>.from(currentList);

    // 1b. Cập nhật UI ngay lập tức bằng cách gán state là một danh sách rỗng
    state = const AsyncData([]);

    // --- BƯỚC 2: ĐỒNG BỘ VỚI SUPABASE TRONG NỀN ---
    SyncStatusService.instance.startSync();
    try {
      // 2a. Chuẩn bị danh sách các tác vụ xóa
      final List<Future> deleteTasks = [];
      for (final item in originalList) {
        deleteTasks.add(supabaseService.deleteTodoItem(item.id));
      }

      // 2b. Thực hiện tất cả các tác vụ xóa song song
      await Future.wait(deleteTasks);

      // Nếu thành công, cập nhật lại trạng thái backup
      _initialItems = [];
      SyncStatusService.instance.setSuccess(message: 'Xoá tất cả todo trong nhóm thành công');
    } catch (e, stackTrace) {
      // --- BƯỚC 3: KHÔI PHỤC LẠI STATE CŨ NẾU THẤT BẠI (ROLLBACK) ---

      // Gán lại state bằng danh sách gốc đã lưu
      state = AsyncValue<List<TodoItem>>.error(
        e,
        stackTrace,
      ).copyWithPrevious(AsyncData(originalList));
      SyncStatusService.instance.setError(message: 'Xoá tất cả todo trong nhóm thất bại.');
    }
  }

  // --- CÁC PHƯƠNG THỨC TIỆN ÍCH KHÁC ---

  // --- HÀM HELPER 1: Chỉ xử lý việc sắp xếp các item cùng cấp ---
  List<TodoItem> _moveSiblingItem({
    required List<TodoItem> currentList,
    required TodoItem draggedItem,
    required TodoItem targetItem,
    required DropPosition position,
  }) {
    final newList = List<TodoItem>.from(currentList);

    //1. Find siblings of the same parent
    final siblings =
        newList.where((i) => i.parentId == draggedItem.parentId).toList();
    siblings.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    //2. Remove dragged item
    siblings.removeWhere((i) => i.id == draggedItem.id);

    //3. Find index to insert
    final targetIndexInSiblings = siblings.indexWhere(
      (i) => i.id == targetItem.id,
    );
    if (targetIndexInSiblings == -1) {
      return currentList; // Không tìm thấy, không thay đổi
    }

    //4. Insert draggedItem
    siblings.insert(
      position == DropPosition.before
          ? targetIndexInSiblings
          : targetIndexInSiblings + 1,
      draggedItem,
    );

    //5. Update order index of siblings
    for (int i = 0; i < siblings.length; i++) {
      final itemToUpdate = siblings[i];
      final originalItemIndex = newList.indexWhere(
        (item) => item.id == itemToUpdate.id,
      );
      if (originalItemIndex != -1) {
        newList[originalItemIndex] = itemToUpdate.copyWith(orderIndex: i);
      }
    }

    //6. Update subIds of parent
    final parentIndex = newList.indexWhere((i) => i.id == draggedItem.parentId);
    if (parentIndex != -1) {
      newList[parentIndex].subTodoIds.clear();
      newList[parentIndex].subTodoIds.addAll(
        siblings.map((i) => i.id).toList(),
      );
    }

    return newList;
  }

  // --- HÀM HELPER 2: Chỉ xử lý việc di chuyển item sang một cha mới ---
  List<TodoItem> _reparentItem({
    required List<TodoItem> currentList,
    required String draggedItemId,
    required String? newParentId,
  }) {
    var newList = List<TodoItem>.from(currentList);

    int draggedItemIndex = newList.indexWhere((i) => i.id == draggedItemId);
    if (draggedItemIndex == -1) return currentList;

    final draggedItem = newList[draggedItemIndex];
    final oldParentId = draggedItem.parentId;

    // Cập nhật cha cũ (xóa ID con)
    if (oldParentId != null) {
      int oldParentIndex = newList.indexWhere((i) => i.id == oldParentId);
      if (oldParentIndex != -1) {
        final oldParent = newList[oldParentIndex];
        final newSubIds = List<String>.from(oldParent.subTodoIds)
          ..remove(draggedItemId);
        newList[oldParentIndex] = oldParent.copyWith(subTodoIds: newSubIds);
      }
    }

    // Cập nhật cha mới (thêm ID con)
    if (newParentId != null) {
      int newParentIndex = newList.indexWhere((i) => i.id == newParentId);
      if (newParentIndex != -1) {
        final newParent = newList[newParentIndex];
        final newSubIds = List<String>.from(newParent.subTodoIds)
          ..add(draggedItemId);
        newList[newParentIndex] = newParent.copyWith(subTodoIds: newSubIds);
      }
    }

    // Cập nhật lại orderIndex của các anh em cũ
    var oldSiblings =
        newList
            .where((i) => i.parentId == oldParentId && i.id != draggedItemId)
            .toList();
    oldSiblings.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    for (int i = 0; i < oldSiblings.length; i++) {
      final itemToUpdate = oldSiblings[i];
      final originalItemIndex = newList.indexWhere(
        (item) => item.id == itemToUpdate.id,
      );
      if (originalItemIndex != -1) {
        newList[originalItemIndex] = itemToUpdate.copyWith(orderIndex: i);
      }
    }

    // Cập nhật item được kéo với parentId và orderIndex mới
    final newSiblings = newList.where((i) => i.parentId == newParentId);
    newList[draggedItemIndex] = draggedItem.copyWith(
      parentId: newParentId,
      orderIndex: newSiblings.length,
    );

    return newList;
  }

  // --- HÀM TỔNG QUÁT: Quyết định logic và gọi hàm helper phù hợp ---
  void moveItem({
    required String draggedItemId,
    required String targetItemId,
    required DropPosition position,
  }) {
    final currentList = state.valueOrNull;
    if (currentList == null) return;

    final draggedItem = currentList.firstWhere(
      (i) => i.id == draggedItemId,
      orElse: () => TodoItem.error,
    );
    final targetItem = currentList.firstWhere(
      (i) => i.id == targetItemId,
      orElse: () => TodoItem.error,
    );

    if (draggedItem.isError ||
        targetItem.isError ||
        draggedItemId == targetItemId) {
      return;
    }

    List<TodoItem> updatedList;

    if (position == DropPosition.on) {
      //reparent
      print('move reparent');
      updatedList = _reparentItem(
        currentList: currentList,
        draggedItemId: draggedItemId,
        newParentId: targetItemId,
      );
    } else {
      if (draggedItem.parentId == targetItem.parentId) {
        print('move same list ${position.toString()}');
        updatedList = _moveSiblingItem(
          currentList: currentList,
          draggedItem: draggedItem,
          targetItem: targetItem,
          position: position,
        );
      } else {
        print('move reparent');
        updatedList = _reparentItem(
          currentList: currentList,
          draggedItemId: draggedItemId,
          newParentId: targetItem.parentId,
        );
        // Sau khi đổi cha, cần sắp xếp lại vị trí trong các anh em mới
        updatedList = _moveSiblingItem(
          currentList: updatedList,
          draggedItem: updatedList.firstWhere((i) => i.id == draggedItemId),
          targetItem: targetItem,
          position: position,
        );
      }
    }

    // Sắp xếp lại lần cuối để đảm bảo toàn bộ orderIndex đúng
    updatedList.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    state = AsyncData(updatedList);
  }

  void startEdit() {
    _initialItems =
        state.valueOrNull?.map((item) => item.copyWith()).toList() ?? [];
  }

  Future<void> saveChanges() async {
    final currentFlatList = state.valueOrNull ?? [];
    final initialFlatList = _initialItems;
    final supabaseService = ref.read(supabaseServiceProvider);

    final List<Future> dbTasks = [];
    final currentIds = currentFlatList.map((e) => e.id).toSet();

    // Tìm các item đã bị xóa
    final deletedItems = initialFlatList.where(
      (item) => !currentIds.contains(item.id),
    );
    for (final item in deletedItems) {
      dbTasks.add(supabaseService.deleteTodoItem(item.id));
    }

    // Tìm các item đã được thêm hoặc cập nhật
    for (final currentItem in currentFlatList) {
      final initialItem = initialFlatList.firstWhere(
        (item) => item.id == currentItem.id,
        orElse: () => TodoItem.error,
      );
      // Nếu là item mới hoặc có sự thay đổi thì upsert
      if (initialItem.isError ||
          currentItem.hasChangesComparedTo(initialItem)) {
        dbTasks.add(supabaseService.upsertTodoItem(currentItem));
      }
    }

    if (dbTasks.isEmpty) return;

    SyncStatusService.instance.startSync();
    // state = const AsyncLoading();
    try {
      await Future.wait(dbTasks);
      // ref.invalidateSelf(); // Tải lại dữ liệu từ server sau khi lưu thành công
      // await future;
      _initialItems = currentFlatList.map((item) => item.copyWith()).toList();
      SyncStatusService.instance.setSuccess();
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      SyncStatusService.instance.setError(message: 'Lưu thay đổi thất bại.');
    }
  }

  void cancelChanges() {
    state = AsyncData(_initialItems);
  }

  TodoItem? findTodoById(String id) {
    return state.valueOrNull?.firstWhere((item) => item.id == id);
  }

  List<String>? findChildrenTodoById(String? id) {
    return state.valueOrNull
        ?.where((item) => item.parentId == id)
        .map((item) => item.id)
        .toList();
  }
}

// Định nghĩa provider
final todoProvider =
    AsyncNotifierProvider.family<TodoNotifier, List<TodoItem>, String>(
      TodoNotifier.new,
    );
