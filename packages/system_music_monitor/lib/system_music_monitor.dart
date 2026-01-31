import 'dart:async';
import 'package:flutter/services.dart';
import 'system_music_info.dart';

class SystemMusicMonitor {
  static const EventChannel _channel =
      EventChannel('com.system_music_monitor/music_stream');
  static const MethodChannel _methodChannel =
      MethodChannel('com.system_music_monitor/player_control');

  static Stream<SystemMusicInfo>? _stream;

  static Stream<SystemMusicInfo> get musicStream {
    _stream ??= _channel.receiveBroadcastStream().map((event) {
      if (event == null) {
        print('Event is null, returning empty SystemMusicInfo');
        return SystemMusicInfo(
          title: '',
          artist: '',
          album: '',
          duration: 0,
          elapsedTime: 0,
          isPlaying: false,
        );
      }
      final musicInfo =
          SystemMusicInfo.fromMap(Map<dynamic, dynamic>.from(event));
      return musicInfo;
    });
    return _stream!;
  }

  static Future<void> playPause() async {
    await _methodChannel.invokeMethod('playPause');
  }

  static Future<void> skipToNext() async {
    await _methodChannel.invokeMethod('skipToNext');
  }

  static Future<void> skipToPrevious() async {
    await _methodChannel.invokeMethod('skipToPrevious');
  }

  static Future<void> rewind() async {
    await _methodChannel.invokeMethod('rewind');
  }
}
