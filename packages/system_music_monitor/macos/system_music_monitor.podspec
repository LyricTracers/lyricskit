Pod::Spec.new do |s|
  s.name             = 'system_music_monitor'
  s.version          = '0.0.1'
  s.summary          = 'A Flutter plugin for monitoring system-wide music playback on macOS.'
  s.description      = <<-DESC
A Flutter plugin for monitoring system-wide music playback on macOS using MediaRemoteAdapter.
                       DESC
  s.homepage         = 'https://github.com/yourusername/system_music_monitor'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'Your Name' => 'your.email@example.com' }
  s.source           = { :path => '.' }
  s.source_files = 'Classes/**/*', 'CIMediaRemote/**/*.{m,h}'
  s.resources = 'Resources/run.pl'
  s.dependency 'FlutterMacOS', '>= 1.0.0'
  s.platform = :osx, '10.13'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'OTHER_LDFLAGS' => '-weak_framework FlutterMacOS' }
  s.swift_version = '5.0'
  s.frameworks = 'AppKit', 'Foundation', 'CoreFoundation'
end
