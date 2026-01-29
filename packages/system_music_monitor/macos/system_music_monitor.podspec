Pod::Spec.new do |s|
  s.name             = 'system_music_monitor'
  s.version          = '0.0.1'
  s.summary          = 'A Flutter plugin for monitoring system-wide music playback on macOS.'
  s.description      = <<-DESC
A Flutter plugin for monitoring system-wide music playback on macOS using MPNowPlayingInfoCenter.
                       DESC
  s.homepage         = 'https://github.com/yourusername/system_music_monitor'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'Your Name' => 'your.email@example.com' }
  s.source           = { :path => '.' }
  s.source_files = 'Classes/**/*'
  s.dependency 'FlutterMacOS', '>= 1.0.0'
  s.platform = :osx, '10.12'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
