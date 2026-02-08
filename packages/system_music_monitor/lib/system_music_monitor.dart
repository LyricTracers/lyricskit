import 'dart:async';
import 'package:flutter/foundation.dart';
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
        debugPrint('Event is null, returning empty SystemMusicInfo');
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
          SystemMusicInfo.fromMap(Map<String, dynamic>.from(event));
      // print('Received music info: $musicInfo');
      return musicInfo;
    });
    return _stream!;
  }

  static Future<void> playPause() async {
    try {
      print('Invoking playPause method');
      final result = await _methodChannel.invokeMethod('playPause');
      print('playPause result: $result');
    } catch (e) {
      print('playPause error: $e');
      debugPrint('Failed to toggle play/pause: $e');
      rethrow;
    }
  }

  static Future<void> play() async {
    try {
      print('Invoking play method');
      await _methodChannel.invokeMethod('play');
    } catch (e) {
      debugPrint('Failed to play: $e');
      rethrow;
    }
  }

  static Future<void> pause() async {
    try {
      print('Invoking pause method');
      await _methodChannel.invokeMethod('pause');
    } catch (e) {
      debugPrint('Failed to pause: $e');
      rethrow;
    }
  }

  static Future<void> setTime(double seconds) async {
    try {
      await _methodChannel.invokeMethod('setTime', seconds);
    } catch (e) {
      debugPrint('Failed to set time: $e');
      rethrow;
    }
  }

  static Future<void> skipToNext() async {
    try {
      print('Invoking skipToNext method');
      await _methodChannel.invokeMethod('skipToNext');
    } catch (e) {
      debugPrint('Failed to skip to next: $e');
      rethrow;
    }
  }

  static Future<void> skipToPrevious() async {
    try {
      print('Invoking skipToPrevious method');
      await _methodChannel.invokeMethod('skipToPrevious');
    } catch (e) {
      debugPrint('Failed to skip to previous: $e');
      rethrow;
    }
  }
}
