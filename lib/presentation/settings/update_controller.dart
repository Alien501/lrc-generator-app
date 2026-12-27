import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../domain/entities/app_update.dart';
import '../providers.dart';

final installedVersionProvider = FutureProvider<AppVersion>(
  (ref) async => AppVersion.parse((await PackageInfo.fromPlatform()).version),
);

sealed class UpdateStatus {
  const UpdateStatus();
}

class UpdateNotChecked extends UpdateStatus {
  const UpdateNotChecked();
}

class UpdateChecking extends UpdateStatus {
  const UpdateChecking();
}

class UpToDate extends UpdateStatus {
  const UpToDate();
}

class UpdateAvailable extends UpdateStatus {
  const UpdateAvailable(this.update);

  final AppUpdate update;
}

class UpdateCheckFailed extends UpdateStatus {
  const UpdateCheckFailed();
}

final updateProvider = NotifierProvider.autoDispose<UpdateController, UpdateStatus>(UpdateController.new);

/// Looks for a newer release, only when asked.
class UpdateController extends Notifier<UpdateStatus> {
  @override
  UpdateStatus build() => const UpdateNotChecked();

  Future<void> check() async {
    if (state is UpdateChecking) return;
    state = const UpdateChecking();
    UpdateStatus result;
    try {
      final installed = await ref.read(installedVersionProvider.future);
      final latest = await ref.read(updateFeedProvider).latest();
      result = latest.version.compareTo(installed) > 0 ? UpdateAvailable(latest) : const UpToDate();
    } on Exception {
      result = const UpdateCheckFailed();
    }
    if (ref.mounted) state = result;
  }
}
