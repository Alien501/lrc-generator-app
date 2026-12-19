import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../domain/entities/app_settings.dart';
import '../library/library_controller.dart';
import '../providers.dart';

final storageGrantedProvider = AsyncNotifierProvider<StorageGrantedController, bool>(StorageGrantedController.new);

final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

/// Whether storage access is granted, kept in step with the library when it changes here.
class StorageGrantedController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(storagePermissionProvider).isGranted();

  Future<void> request() async {
    await ref.read(storagePermissionProvider).request();
    await recheck();
  }

  Future<void> openSystemSettings() => ref.read(storagePermissionProvider).openSystemSettings();

  /// Called on return from system settings, where access may have been granted or revoked.
  Future<void> recheck() async {
    ref.invalidateSelf();
    await future;
    await ref.read(libraryProvider.notifier).recheckAccess();
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() => ref.watch(settingsStoreProvider).load();

  Future<void> change(AppSettings Function(AppSettings current) change) async {
    final next = change(await future);
    state = AsyncData(next);
    await ref.read(settingsStoreProvider).save(next);
  }
}
