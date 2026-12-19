/// Access to the phone's files: needed to list songs, read `.lrc` files and save new ones.
abstract interface class StoragePermission {
  Future<bool> isGranted();

  /// Shows the system prompt (or settings page). Returns whether access was granted.
  Future<bool> request();

  /// Opens the app's system settings, where access can also be revoked.
  Future<void> openSystemSettings();
}
