import '../entities/app_update.dart';

/// Where the newest release is announced.
abstract interface class UpdateFeed {
  /// Throws an [Exception] when it cannot be reached or read.
  Future<AppUpdate> latest();
}
