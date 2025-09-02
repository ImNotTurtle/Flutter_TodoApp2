// Widget hiển thị UI
import 'package:flutter/material.dart';
import 'package:todo_app/models/sync_state.dart';
import 'package:todo_app/services/sync_state_service.dart';

class SyncStatusBar extends StatelessWidget {
  const SyncStatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SyncState>(
      valueListenable: SyncStatusService.instance.state,
      builder: (context, syncState, child) {
        final bool isVisible = syncState.status != SyncStatus.idle;

        // Bọc toàn bộ logic trong một AnimatedSwitcher
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          // transitionBuilder cho phép tùy chỉnh hiệu ứng chuyển động
          transitionBuilder: (Widget child, Animation<double> animation) {
            // Tạo hiệu ứng trượt từ dưới lên (và ngược lại)
            final slideAnimation = Tween<Offset>(
              begin: const Offset(0.0, 1.0),
              // begin: const Offset(0.0, 1.0), // Bắt đầu từ bên dưới
              end: Offset.zero, // Kết thúc ở vị trí hiện tại
            ).animate(animation);

            // Kết hợp hiệu ứng trượt và mờ
            return SlideTransition(position: slideAnimation, child: child);
          },
          // Widget con sẽ thay đổi dựa trên trạng thái isVisible
          child:
              isVisible
                  ? _buildStatusBarContent(
                    context,
                    syncState,
                  ) // Widget thanh trạng thái
                  : const SizedBox.shrink(
                    key: ValueKey('empty'),
                  ), // Widget trống
        );
      },
    );
  }

  // Tách nội dung của status bar ra một hàm riêng để code gọn gàng hơn
  Widget _buildStatusBarContent(BuildContext context, SyncState syncState) {
    IconData icon;
    Color backgroundColor;
    switch (syncState.status) {
      case SyncStatus.syncing:
        icon = Icons.sync;
        backgroundColor = Colors.blueGrey;
        break;
      case SyncStatus.success:
        icon = Icons.check_circle;
        backgroundColor = Colors.green;
        break;
      case SyncStatus.error:
        icon = Icons.error;
        backgroundColor = Theme.of(context).colorScheme.error;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      // Thêm key để AnimatedSwitcher biết đây là một widget khác với SizedBox
      key: const ValueKey('statusBar'),
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          if (syncState.status == SyncStatus.syncing)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          else
            Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              syncState.message,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: Colors.white),
            onPressed: () => SyncStatusService.instance.reset(),
          ),
        ],
      ),
    );
  }
}
