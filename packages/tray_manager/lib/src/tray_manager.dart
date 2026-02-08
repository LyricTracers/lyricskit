import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:menu_base/menu_base.dart';
import 'package:path/path.dart' as path;
import 'package:shortid/shortid.dart';
import 'package:tray_manager/src/helpers/sandbox.dart';
import 'package:tray_manager/src/tray_listener.dart';
import 'package:tray_manager/src/music_player_listener.dart';

const kEventOnTrayIconMouseDown = 'onTrayIconMouseDown';
const kEventOnTrayIconMouseUp = 'onTrayIconMouseUp';
const kEventOnTrayIconRightMouseDown = 'onTrayIconRightMouseDown';
const kEventOnTrayIconRightMouseUp = 'onTrayIconRightMouseUp';
const kEventOnTrayMenuItemClick = 'onTrayMenuItemClick';
const kEventOnMusicPlayerPlayPause = 'onMusicPlayerPlayPause';
const kEventOnMusicPlayerPrevious = 'onMusicPlayerPrevious';
const kEventOnMusicPlayerNext = 'onMusicPlayerNext';
const kEventOnMusicPlayerRestart = 'onMusicPlayerRestart';
const kEventOnMusicPlayerFullscreen = 'onMusicPlayerFullscreen';
const kEventOnMusicPlayerQuit = 'onMusicPlayerQuit';

enum TrayIconPosition { left, right }

class TrayManager {
  TrayManager._() {
    _channel.setMethodCallHandler(_methodCallHandler);
  }

  /// The shared instance of [TrayManager].
  static final TrayManager instance = TrayManager._();

  final MethodChannel _channel = const MethodChannel('tray_manager');

  final ObserverList<TrayListener> _listeners = ObserverList<TrayListener>();

  double get _devicePixelRatio {
    final flutterView = WidgetsBinding.instance.platformDispatcher.views.single;
    return MediaQueryData.fromView(flutterView).devicePixelRatio;
  }

  Menu? _menu;

  Future<void> _methodCallHandler(MethodCall call) async {
    final isMusicPlayerEvent = call.method.startsWith('onMusicPlayer');

    if (isMusicPlayerEvent) {
      for (final MusicPlayerListener listener
          in _listeners.whereType<MusicPlayerListener>()) {
        switch (call.method) {
          case kEventOnMusicPlayerPlayPause:
            listener.onMusicPlayerPlayPause();
            break;
          case kEventOnMusicPlayerPrevious:
            listener.onMusicPlayerPrevious();
            break;
          case kEventOnMusicPlayerNext:
            listener.onMusicPlayerNext();
            break;
          case kEventOnMusicPlayerRestart:
            listener.onMusicPlayerRestart();
            break;
          case kEventOnMusicPlayerFullscreen:
            listener.onMusicPlayerFullscreen();
            break;
          case kEventOnMusicPlayerQuit:
            listener.onMusicPlayerQuit();
            break;
        }
      }
    } else {
      for (final TrayListener listener in _listeners) {
        switch (call.method) {
          case kEventOnTrayIconMouseDown:
            listener.onTrayIconMouseDown();
            break;
          case kEventOnTrayIconMouseUp:
            listener.onTrayIconMouseUp();
            break;
          case kEventOnTrayIconRightMouseDown:
            listener.onTrayIconRightMouseDown();
            break;
          case kEventOnTrayIconRightMouseUp:
            listener.onTrayIconRightMouseUp();
            break;
          case kEventOnTrayMenuItemClick:
            int id = call.arguments['id'];
            MenuItem? menuItem = _menu?.getMenuItemById(id);
            if (menuItem != null) {
              bool? oldChecked = menuItem.checked;
              if (menuItem.onClick != null) {
                menuItem.onClick?.call(menuItem);
              }
              listener.onTrayMenuItemClick(menuItem);

              bool? newChecked = menuItem.checked;
              if (oldChecked != newChecked) {
                await setContextMenu(_menu!);
              }
            }
            break;
        }
      }
    }
  }

  /// Whether any listeners are currently registered.
  bool get hasListeners {
    return _listeners.isNotEmpty;
  }

  /// Register a closure to be called when the tray events.
  void addListener(TrayListener listener) {
    _listeners.add(listener);
  }

  /// Remove a previously registered closure from the list of closures that are
  /// notified when the tray events.
  void removeListener(TrayListener listener) {
    _listeners.remove(listener);
  }

  // Destroys the tray icon immediately.
  Future<void> destroy() async {
    await _channel.invokeMethod('destroy');
  }

  /// Sets the image associated with this tray icon.
  ///
  /// [iconPath] is the path to the image file.
  ///
  /// However, if the app is running in a sandbox like Flatpak or Snap,
  /// [iconPath] should be the name of the icon as specified in the app's
  /// manifest file, without the path or file extension. For example, if the
  /// icon is specified as `org.example.app` in the Flatpak manifest file, then
  /// the icon should be passed as `org.example.app`.
  Future<void> setIcon(
    String iconPath, {
    bool isTemplate = false, // macOS only
    TrayIconPosition iconPosition = TrayIconPosition.left, // macOS only
    int iconSize = 18, // macOS only
  }) async {
    final Map<String, dynamic> arguments = {
      'id': shortid.generate(),
      'iconPath': path.joinAll([
        path.dirname(Platform.resolvedExecutable),
        'data/flutter_assets',
        iconPath,
      ]),
      'isTemplate': isTemplate,
      'iconPosition': iconPosition.name,
      'iconSize': iconSize,
    };

    switch (defaultTargetPlatform) {
      case TargetPlatform.linux:
        if (runningInSandbox()) {
          // Pass the icon name as specified if running in a sandbox.
          //
          // This is required because when running in a sandbox, paths are not
          // the same as seen by the app and the host system.
          arguments['iconPath'] = iconPath;
        }
        break;
      case TargetPlatform.macOS:
        // Add the icon as base64 string
        ByteData imageData = await rootBundle.load(iconPath);
        String base64Icon = base64Encode(imageData.buffer.asUint8List());
        arguments['base64Icon'] = base64Icon;
        break;
      default:
        break;
    }

    await _channel.invokeMethod('setIcon', arguments);
  }

  /// Removes the image associated with this tray icon.
  ///
  /// @platforms macos
  Future<void> removeIcon() async {
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      await _channel.invokeMethod('removeIcon');
    }
  }

  /// Sets the icon position of the tray icon.
  ///
  /// @platforms macos
  Future<void> setIconPosition(TrayIconPosition trayIconPosition) async {
    final arguments = <String, dynamic>{
      'iconPosition': trayIconPosition.name,
    };
    await _channel.invokeMethod('setIconPosition', arguments);
  }

  /// Sets the hover text for this tray icon.
  ///
  /// Must be called after the icon is set.
  /// ```dart
  /// await trayManager.setIcon(...);
  /// await trayManager.setToolTip(...);
  /// ```
  Future<void> setToolTip(String toolTip) async {
    final Map<String, dynamic> arguments = {
      'toolTip': toolTip,
    };
    await _channel.invokeMethod('setToolTip', arguments);
  }

  /// Sets the title for this tray icon.
  Future<void> setTitle(String title) async {
    final Map<String, dynamic> arguments = {
      'title': title,
    };
    await _channel.invokeMethod('setTitle', arguments);
  }

  /// Sets the marquee label for this tray icon.
  ///
  /// [label] is the text to display in the marquee.
  /// [width] is the width of the status item in points. Defaults to 200.
  ///
  /// @platforms macos
  Future<void> setMarqueeLabel(String label, {double width = 200}) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError('setMarqueeLabel is only supported on macOS');
    }
    final Map<String, dynamic> arguments = {
      'label': label,
      'width': width,
    };
    await _channel.invokeMethod('setMarqueeLabel', arguments);
  }

  /// Sets the font size for this tray icon using system default font.
  ///
  /// [fontSize] is the size of the font in points.
  ///
  /// @platforms macos
  Future<void> setFontSize(double fontSize) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError('setFontSize is only supported on macOS');
    }
    final Map<String, dynamic> arguments = {
      'fontSize': fontSize,
    };
    await _channel.invokeMethod('setFontSize', arguments);
  }

  /// Sets whether the marquee label should loop.
  ///
  /// [loop] if true, the marquee will loop continuously. If false, it will
  /// scroll once and stop when the rightmost text is visible.
  ///
  /// @platforms macos
  Future<void> setMarqueeLoop(bool loop) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError('setMarqueeLoop is only supported on macOS');
    }
    final Map<String, dynamic> arguments = {
      'loop': loop,
    };
    await _channel.invokeMethod('setMarqueeLoop', arguments);
  }

  /// Sets the context menu for this icon.
  Future<void> setContextMenu(Menu menu) async {
    _menu = menu;
    final Map<String, dynamic> arguments = {
      'menu': menu.toJson(),
    };
    await _channel.invokeMethod('setContextMenu', arguments);
  }

  /// Pops up the context menu of the tray icon.
  ///
  /// [bringAppToFront] If true, the app will be brought to the front when the
  /// context menu is shown. Only works on Windows.
  Future<void> popUpContextMenu({
    @Deprecated(
      'This parameter is only supported on Windows and will be removed in the future.',
    )
    bool bringAppToFront = false,
  }) async {
    final Map<String, dynamic> arguments = {
      'bringAppToFront': bringAppToFront,
    };
    await _channel.invokeMethod('popUpContextMenu', arguments);
  }

  /// The bounds of this tray icon.
  Future<Rect?> getBounds() async {
    final Map<String, dynamic> arguments = {
      'devicePixelRatio': _devicePixelRatio,
    };
    final Map<dynamic, dynamic>? resultData = await _channel.invokeMethod(
      'getBounds',
      arguments,
    );
    if (resultData == null) {
      return null;
    }
    return Rect.fromLTWH(
      resultData['x'],
      resultData['y'],
      resultData['width'],
      resultData['height'],
    );
  }

  /// Sets up a music player popover with playback controls.
  ///
  /// This creates a popover with:
  /// - Left side: Album artwork
  /// - Right side: Song title and artist
  /// - Playback controls: Previous, Play/Pause, Next
  /// - Progress bar with current time and total time
  /// - Frosted glass background with artwork-based color
  ///
  /// When the popover is set, left-clicking the tray icon will show it,
  /// and right-clicking will show the context menu.
  ///
  /// [defaultArtwork] is the base64 encoded default artwork image.
  ///
  /// @platforms macos
  Future<void> setMusicPlayerPopover({String? defaultArtwork}) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError(
          'setMusicPlayerPopover is only supported on macOS');
    }
    final Map<String, dynamic> arguments = {};
    if (defaultArtwork != null) {
      arguments['defaultArtwork'] = defaultArtwork;
    }
    await _channel.invokeMethod('setMusicPlayerPopover', arguments);
  }

  /// Pops up the music player popover.
  ///
  /// This method manually shows the music player popover, similar to
  /// [popUpContextMenu]. If the popover is already shown, it will be closed.
  ///
  /// @platforms macos
  Future<void> popUpMusicPlayerPopover() async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError(
          'popUpMusicPlayerPopover is only supported on macOS');
    }
    await _channel.invokeMethod('popUpMusicPlayerPopover');
  }

  /// Updates the album artwork in the music player popover.
  ///
  /// [base64Artwork] is the base64 encoded image data.
  ///
  /// @platforms macos
  Future<void> updateMusicPlayerArtwork(String base64Artwork) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError(
          'updateMusicPlayerArtwork is only supported on macOS');
    }
    final Map<String, dynamic> arguments = {
      'base64Artwork': base64Artwork,
    };
    await _channel.invokeMethod('updateMusicPlayerArtwork', arguments);
  }

  /// Updates the song information in the music player popover.
  ///
  /// [title] is the song title.
  /// [artist] is the artist name.
  ///
  /// @platforms macos
  Future<void> updateMusicPlayerInfo(String title, String artist) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError(
          'updateMusicPlayerInfo is only supported on macOS');
    }
    final Map<String, dynamic> arguments = {
      'title': title,
      'artist': artist,
    };
    await _channel.invokeMethod('updateMusicPlayerInfo', arguments);
  }

  /// Updates the playback progress in the music player popover.
  ///
  /// [currentTime] is the current playback position in seconds.
  /// [totalTime] is the total duration in seconds.
  ///
  /// @platforms macos
  Future<void> updateMusicPlayerProgress(
      double currentTime, double totalTime) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError(
          'updateMusicPlayerProgress is only supported on macOS');
    }
    final Map<String, dynamic> arguments = {
      'currentTime': currentTime,
      'totalTime': totalTime,
    };
    await _channel.invokeMethod('updateMusicPlayerProgress', arguments);
  }

  /// Updates the play state in the music player popover.
  ///
  /// [isPlaying] is true if music is playing, false if paused.
  ///
  /// @platforms macos
  Future<void> updateMusicPlayerPlayState(bool isPlaying) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      throw UnsupportedError(
          'updateMusicPlayerPlayState is only supported on macOS');
    }
    final Map<String, dynamic> arguments = {
      'isPlaying': isPlaying,
    };
    await _channel.invokeMethod('updateMusicPlayerPlayState', arguments);
  }

  Future<bool> getIsPopoverShown() async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      return false;
    }
    final bool? result = await _channel.invokeMethod('getIsPopoverShown');
    return result ?? false;
  }
}

final trayManager = TrayManager.instance;
