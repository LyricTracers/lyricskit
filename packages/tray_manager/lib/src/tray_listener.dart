import 'package:menu_base/menu_base.dart';

abstract mixin class TrayListener {
  /// Emitted when the mouse clicks the tray icon.
  void onTrayIconMouseDown() {}

  /// Emitted when the mouse is released from clicking the tray icon.
  void onTrayIconMouseUp() {}

  void onTrayIconRightMouseDown() {}

  void onTrayIconRightMouseUp() {}

  void onTrayMenuItemClick(MenuItem menuItem) {}

  /// Emitted when the play/pause button is clicked in the music player popover.
  void onMusicPlayerPlayPause() {}

  /// Emitted when the previous button is clicked in the music player popover.
  void onMusicPlayerPrevious() {}

  /// Emitted when the next button is clicked in the music player popover.
  void onMusicPlayerNext() {}

  /// Emitted when the user seeks to a new position in the music player popover.
  void onMusicPlayerSeek(double position) {}
}
