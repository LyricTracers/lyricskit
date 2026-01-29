import 'dart:async';
import 'package:flutter/services.dart';
import 'system_music_info.dart';

class SystemMusicMonitor {
  static const EventChannel _channel =
      EventChannel('com.system_music_monitor/music_stream');

  static Stream<SystemMusicInfo>? _stream;

  static Stream<SystemMusicInfo> get musicStream {
    print('Getting musicStream, _stream is null: ${_stream == null}');
    _stream ??= _channel.receiveBroadcastStream().map((event) {
      // print('Received event from native: $event');
      print('Event type: ${event.runtimeType}');
      if (event == null) {
        print('Event is null, returning empty SystemMusicInfo');
        return SystemMusicInfo(
          title: '',
          artist: '',
          album: '',
        );
      }
      // print('Converting event to SystemMusicInfo: $event');
      final musicInfo =
          SystemMusicInfo.fromMap(Map<dynamic, dynamic>.from(event));
      print('Created SystemMusicInfo: $musicInfo');
      print('SystemMusicInfo title: ${musicInfo.title}');
      print('SystemMusicInfo artist: ${musicInfo.artist}');
      return musicInfo;
    });
    print('Returning stream: $_stream');
    return _stream!;
  }
}
