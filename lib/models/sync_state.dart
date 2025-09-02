import 'package:flutter/material.dart';

enum SyncStatus { idle, syncing, success, error }

@immutable
class SyncState {
  final SyncStatus status;
  final String message;

  const SyncState({required this.status, required this.message});

  factory SyncState.idle() => const SyncState(status: SyncStatus.idle, message: '');
  factory SyncState.syncing() => const SyncState(status: SyncStatus.syncing, message: 'Đang đồng bộ...');
  factory SyncState.success(String message) => SyncState(status: SyncStatus.success, message: message);
  factory SyncState.error(String message) => SyncState(status: SyncStatus.error, message: message);
}