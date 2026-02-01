import 'package:tray_manager/src/tray_listener.dart';

abstract class MusicPlayerListener with TrayListener {
  void onMusicPlayerPlayPause() {}

  void onMusicPlayerPrevious() {}

  void onMusicPlayerNext() {}

  void onMusicPlayerFullscreen() {}

  void onMusicPlayerQuit() {}
}
