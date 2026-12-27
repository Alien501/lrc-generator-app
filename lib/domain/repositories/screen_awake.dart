/// Keeps the screen from turning off during long work, which Android would otherwise pause.
abstract interface class ScreenAwake {
  Future<void> keepOn(bool on);
}
