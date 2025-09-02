import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:todo_app/models/sync_state.dart';

class SyncStatusService {
  // --- Cấu trúc Singleton ---
  SyncStatusService._();
  static final SyncStatusService instance = SyncStatusService._();
  // -------------------------

  final ValueNotifier<SyncState> state = ValueNotifier(SyncState.idle());
  Timer? _resetTimer;

  void startSync() {
    _resetTimer?.cancel();
    state.value = SyncState.syncing();
  }

  void setSuccess({String message = 'Đã lưu tất cả thay đổi'}) {
    reset();
    state.value = SyncState.success(message);
    // Tự động quay về trạng thái idle sau 3 giây
    _resetTimer = Timer(const Duration(seconds: 3), reset);
  }

  void setError({String message = 'Lưu thất bại, vui lòng thử lại'}) {
    reset();
    state.value = SyncState.error(message);
    // Tự động quay về trạng thái idle sau 5 giây
    _resetTimer = Timer(const Duration(seconds: 5), reset);
  }

  void reset() {
    state.value = SyncState.idle();
  }
}