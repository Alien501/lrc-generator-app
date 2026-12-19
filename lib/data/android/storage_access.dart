import 'package:permission_handler/permission_handler.dart';

import '../../domain/repositories/storage_permission.dart';
import 'media_channel.dart';

/// Reading `.lrc` files and writing next to songs needs more than audio access:
/// "All files access" on Android 11+, plain storage permission before that.
class StorageAccess implements StoragePermission {
  StorageAccess(this._channel);

  final MediaChannel _channel;

  Future<Permission> _permission() async =>
      await _channel.sdkInt() >= 30 ? Permission.manageExternalStorage : Permission.storage;

  @override
  Future<bool> isGranted() async => (await _permission()).isGranted;

  @override
  Future<bool> request() async => (await (await _permission()).request()).isGranted;

  @override
  Future<void> openSystemSettings() => openAppSettings();
}
