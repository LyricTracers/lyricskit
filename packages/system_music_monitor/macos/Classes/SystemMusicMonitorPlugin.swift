import FlutterMacOS
import Cocoa
import MediaPlayer
import Foundation

// MARK: - MediaRemote Private API

private typealias MRMediaRemoteGetNowPlayingInfoFunc = @convention(c) (DispatchQueue, @escaping (CFDictionary?) -> Void) -> Void
private typealias MRMediaRemoteRegisterForNowPlayingNotificationsFunc = @convention(c) (DispatchQueue) -> Void
private typealias MRMediaRemoteUnregisterForNowPlayingNotificationsFunc = @convention(c) () -> Void
private typealias MRMediaRemoteSendCommandFunc = @convention(c) (Int32, AnyObject?) -> Void

// MARK: - Symbol Storage

private var MRMediaRemoteGetNowPlayingInfo: MRMediaRemoteGetNowPlayingInfoFunc?
private var MRMediaRemoteRegisterForNowPlayingNotifications: MRMediaRemoteRegisterForNowPlayingNotificationsFunc?
private var MRMediaRemoteUnregisterForNowPlayingNotifications: MRMediaRemoteUnregisterForNowPlayingNotificationsFunc?
private var MRMediaRemoteSendCommand: MRMediaRemoteSendCommandFunc?
private var MRMediaRemoteHandle: UnsafeMutableRawPointer?

// MARK: - Load MediaRemote

private var MRIsMediaRemoteLoaded = false

private func loadMediaRemote() {
    guard !MRIsMediaRemoteLoaded else { return }
    
    guard let handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY) else {
        return
    }
    
    MRMediaRemoteHandle = handle
    
    MRMediaRemoteGetNowPlayingInfo = unsafeBitCast(
        dlsym(handle, "MRMediaRemoteGetNowPlayingInfo"),
        to: MRMediaRemoteGetNowPlayingInfoFunc?.self
    )
    
    MRMediaRemoteRegisterForNowPlayingNotifications = unsafeBitCast(
        dlsym(handle, "MRMediaRemoteRegisterForNowPlayingNotifications"),
        to: MRMediaRemoteRegisterForNowPlayingNotificationsFunc?.self
    )
    
    MRMediaRemoteUnregisterForNowPlayingNotifications = unsafeBitCast(
        dlsym(handle, "MRMediaRemoteUnregisterForNowPlayingNotifications"),
        to: MRMediaRemoteUnregisterForNowPlayingNotificationsFunc?.self
    )
    
    MRMediaRemoteSendCommand = unsafeBitCast(
        dlsym(handle, "MRMediaRemoteSendCommand"),
        to: MRMediaRemoteSendCommandFunc?.self
    )
    
    MRIsMediaRemoteLoaded = true
}

// MARK: - Notification Names

private let kMRMediaRemoteNowPlayingInfoDidChangeNotification = "kMRMediaRemoteNowPlayingInfoDidChangeNotification"
private let kMusicInfoDidChangeNotification = "com.system_music_monitor.musicInfoDidChange"

// MARK: - Keys

private let kMRMediaRemoteNowPlayingInfoTitle = "kMRMediaRemoteNowPlayingInfoTitle"
private let kMRMediaRemoteNowPlayingInfoArtist = "kMRMediaRemoteNowPlayingInfoArtist"
private let kMRMediaRemoteNowPlayingInfoAlbum = "kMRMediaRemoteNowPlayingInfoAlbum"
private let kMRMediaRemoteNowPlayingInfoDuration = "kMRMediaRemoteNowPlayingInfoDuration"
private let kMRMediaRemoteNowPlayingInfoElapsedTime = "kMRMediaRemoteNowPlayingInfoElapsedTime"
private let kMRMediaRemoteNowPlayingInfoTimestamp = "kMRMediaRemoteNowPlayingInfoTimestamp"
private let kMRMediaRemoteNowPlayingInfoPlaybackRate = "kMRMediaRemoteNowPlayingInfoPlaybackRate"
private let kMRMediaRemoteNowPlayingInfoArtworkData = "kMRMediaRemoteNowPlayingInfoArtworkData"

// MARK: - Command Constants

private let kMRPlay = 0
private let kMRPause = 1
private let kMRTogglePlayPause = 2
private let kMRStop = 3
private let kMRNextTrack = 4
private let kMRPreviousTrack = 5

// MARK: - SystemMusicMonitorPlugin

public class SystemMusicMonitorPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
    private static var instance: SystemMusicMonitorPlugin?
    private var eventSink: FlutterEventSink?
    private var methodChannel: FlutterMethodChannel?
    private var nowPlayingObserver: NSObjectProtocol?
    private var lastMusicInfo: [String: Any] = [:]
    private var progressTimer: Timer?
    private var currentMusicInfo: [String: Any]?
    private var lastSentElapsedTime: Double = 0
    private var lastSentIsPlaying: Bool = false
    private var startTime: Date?
    private var pausedElapsedTime: Double = 0
    private let playerQueue = DispatchQueue(label: "com.system_music_monitor.player", qos: .userInitiated)
    private var updateQueue = DispatchQueue(label: "com.system_music_monitor.update", qos: .userInitiated)
    private var lastUpdateTime: Date = Date.distantPast
    private let updateThrottleInterval: TimeInterval = 0.3
    private var pendingEvent: (sink: FlutterEventSink, event: Any?)?
    private var pendingWorkItem: DispatchWorkItem?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let eventChannel = FlutterEventChannel(
            name: "com.system_music_monitor/music_stream",
            binaryMessenger: registrar.messenger
        )
        let methodChannel = FlutterMethodChannel(
            name: "com.system_music_monitor/player_control",
            binaryMessenger: registrar.messenger
        )
        let instance = SystemMusicMonitorPlugin()
        SystemMusicMonitorPlugin.instance = instance
        instance.methodChannel = methodChannel
        eventChannel.setStreamHandler(instance)
        methodChannel.setMethodCallHandler(instance.handle)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "playPause":
            playPause(result)
        case "skipToNext":
            skipToNext(result)
        case "skipToPrevious":
            skipToPrevious(result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func playPause(_ result: @escaping FlutterResult) {
        guard MRMediaRemoteSendCommand != nil else {
            result(FlutterError(code: "NOT_AVAILABLE", message: "MediaRemote is not available", details: nil))
            return
        }
        MRMediaRemoteSendCommand?(Int32(kMRTogglePlayPause), nil)
        result(true)
    }

    private func skipToNext(_ result: @escaping FlutterResult) {
        guard MRMediaRemoteSendCommand != nil else {
            result(FlutterError(code: "NOT_AVAILABLE", message: "MediaRemote is not available", details: nil))
            return
        }
        MRMediaRemoteSendCommand?(Int32(kMRNextTrack), nil)
        result(true)
    }

    private func skipToPrevious(_ result: @escaping FlutterResult) {
        guard MRMediaRemoteSendCommand != nil else {
            result(FlutterError(code: "NOT_AVAILABLE", message: "MediaRemote is not available", details: nil))
            return
        }
        MRMediaRemoteSendCommand?(Int32(kMRPreviousTrack), nil)
        result(true)
    }

    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events

        loadMediaRemote()

        guard MRIsMediaRemoteLoaded else {
            return FlutterError(code: "UNAVAILABLE", message: "MediaRemote framework is not available", details: nil)
        }

        registerNotificationObserver()
        
        lastMusicInfo = [:]
        lastSentElapsedTime = 0
        lastSentIsPlaying = false
        startTime = nil
        pausedElapsedTime = 0
        lastUpdateTime = Date.distantPast
        fetchNowPlayingInfo()

        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        unregisterNotificationObserver()
        stopProgressTimer()
        eventSink = nil
        lastMusicInfo = [:]
        currentMusicInfo = nil
        startTime = nil
        pausedElapsedTime = 0
        lastUpdateTime = Date.distantPast
        pendingEvent = nil
        pendingWorkItem?.cancel()
        pendingWorkItem = nil
        return nil
    }

    private func registerNotificationObserver() {
        if nowPlayingObserver != nil {
            return
        }

        MRMediaRemoteRegisterForNowPlayingNotifications?(playerQueue)
        
        nowPlayingObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name(kMRMediaRemoteNowPlayingInfoDidChangeNotification),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.fetchNowPlayingInfo()
        }
    }

    private func unregisterNotificationObserver() {
        if let observer = nowPlayingObserver {
            NotificationCenter.default.removeObserver(observer)
            nowPlayingObserver = nil
        }
        MRMediaRemoteUnregisterForNowPlayingNotifications?()
    }

    private func fetchNowPlayingInfo() {
        MRMediaRemoteGetNowPlayingInfo?(playerQueue) { [weak self] infoDict in
            DispatchQueue.main.async {
                if infoDict == nil {
                    self?.handlePermissionError()
                } else {
                    self?.handleNowPlayingInfo(infoDict)
                }
            }
        }
    }

    private func handlePermissionError() {
        guard let sink = eventSink else {
            return
        }
        
        let errorInfo: [String: Any] = [
            "title": "",
            "artist": "",
            "album": "",
            "duration": 0,
            "elapsedTime": 0,
            "isPlaying": false,
            "artworkUrl": "",
            "error": "PERMISSION_DENIED",
            "errorMessage": "MediaRemote access is not permitted on macOS 15.4+. Please check app entitlements."
        ]
        
        if !lastMusicInfo.isEmpty {
            lastMusicInfo = [:]
            DispatchQueue.main.async {
                sink(errorInfo)
            }
        }
    }

    private func handleNowPlayingInfo(_ infoDict: CFDictionary?) {
        guard let sink = eventSink else {
            return
        }

        guard let dict = infoDict as? [String: Any] else {
            if !lastMusicInfo.isEmpty {
                lastMusicInfo = [:]
                DispatchQueue.main.async {
                    sink(nil)
                }
            }
            return
        }

        let title = dict[kMRMediaRemoteNowPlayingInfoTitle] as? String ?? ""
        let artist = dict[kMRMediaRemoteNowPlayingInfoArtist] as? String ?? ""
        let album = dict[kMRMediaRemoteNowPlayingInfoAlbum] as? String ?? ""
        let duration = (dict[kMRMediaRemoteNowPlayingInfoDuration] as? Double ?? 0) * 1000
        let elapsedTime = (dict[kMRMediaRemoteNowPlayingInfoElapsedTime] as? Double ?? 0) * 1000
        let timestamp = dict[kMRMediaRemoteNowPlayingInfoTimestamp] as? Date
        let playbackRate = dict[kMRMediaRemoteNowPlayingInfoPlaybackRate] as? Double ?? 0
        let isPlaying = playbackRate > 0

        let currentElapsedTime: Double
        if isPlaying {
            if let timestamp = timestamp {
                startTime = timestamp.addingTimeInterval(-elapsedTime / 1000)
            } else if elapsedTime > 0 {
                startTime = Date(timeIntervalSinceNow: -elapsedTime / 1000)
            } else {
                startTime = nil
            }
            
            if let startTime = startTime {
                currentElapsedTime = Date().timeIntervalSince(startTime) * 1000
            } else {
                currentElapsedTime = elapsedTime
            }
        } else {
            pausedElapsedTime = elapsedTime
            currentElapsedTime = elapsedTime
        }

        var info: [String: Any] = [
            "title": title,
            "artist": artist,
            "album": album,
            "duration": duration > 0 ? duration : 0,
            "elapsedTime": max(0, currentElapsedTime),
            "isPlaying": isPlaying,
            "artworkUrl": "",
        ]

        if let artworkData = dict[kMRMediaRemoteNowPlayingInfoArtworkData] as? Data {
            let base64 = artworkData.base64EncodedString(options: [])
            info["artworkUrl"] = "data:image/png;base64,\(base64)"
        }

        let currentInfo: [String: Any] = [
            "title": title,
            "artist": artist,
            "album": album,
            "isPlaying": isPlaying,
        ]

        let hasChanged = lastMusicInfo["title"] as? String != title ||
                        lastMusicInfo["artist"] as? String != artist ||
                        lastMusicInfo["album"] as? String != album ||
                        lastMusicInfo["isPlaying"] as? Bool != isPlaying

        if hasChanged {
            lastMusicInfo = currentInfo
            currentMusicInfo = info
            lastSentElapsedTime = currentElapsedTime
            lastSentIsPlaying = isPlaying
            sendEvent(sink, info, throttle: true)
        } else {
            currentMusicInfo = info
        }
        
        if isPlaying {
            startProgressTimer()
        } else {
            stopProgressTimer()
        }
    }

    private func sendEvent(_ sink: @escaping FlutterEventSink, _ event: Any?, throttle: Bool = true) {
        guard throttle else {
            DispatchQueue.main.async {
                sink(event)
                if let eventDict = event as? [String: Any] {
                    NotificationCenter.default.post(
                        name: NSNotification.Name(kMusicInfoDidChangeNotification),
                        object: nil,
                        userInfo: eventDict
                    )
                }
            }
            return
        }
        
        updateQueue.async { [weak self] in
            guard let self = self else { return }
            
            let now = Date()
            let timeSinceLastUpdate = now.timeIntervalSince(self.lastUpdateTime)
            
            if timeSinceLastUpdate < self.updateThrottleInterval {
                self.pendingEvent = (sink, event)
                
                if self.pendingWorkItem == nil {
                    let workItem = DispatchWorkItem { [weak self] in
                        guard let self = self else { return }
                        if let pending = self.pendingEvent {
                            self.lastUpdateTime = Date()
                            DispatchQueue.main.async {
                                pending.sink(pending.event)
                                if let eventDict = pending.event as? [String: Any] {
                                    NotificationCenter.default.post(
                                        name: NSNotification.Name(kMusicInfoDidChangeNotification),
                                        object: nil,
                                        userInfo: eventDict
                                    )
                                }
                            }
                            self.pendingEvent = nil
                        }
                        self.pendingWorkItem = nil
                    }
                    self.pendingWorkItem = workItem
                    let delay = self.updateThrottleInterval - timeSinceLastUpdate
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
                }
            } else {
                self.lastUpdateTime = now
                DispatchQueue.main.async {
                    sink(event)
                    if let eventDict = event as? [String: Any] {
                        NotificationCenter.default.post(
                            name: NSNotification.Name(kMusicInfoDidChangeNotification),
                            object: nil,
                            userInfo: eventDict
                        )
                    }
                }
            }
        }
    }

    private func startProgressTimer() {
        if progressTimer != nil {
            return
        }
        progressTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateProgress()
        }
    }

    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func updateProgress() {
        guard let sink = eventSink,
              let info = currentMusicInfo else {
            return
        }

        let isPlaying = info["isPlaying"] as? Bool ?? false
        let currentElapsedTime: Double
        
        if isPlaying, let startTime = startTime {
            currentElapsedTime = Date().timeIntervalSince(startTime) * 1000
        } else {
            currentElapsedTime = pausedElapsedTime
        }

        let elapsedTimeChanged = abs(currentElapsedTime - lastSentElapsedTime) > 100

        if elapsedTimeChanged {
            var updatedInfo = info
            updatedInfo["elapsedTime"] = max(0, currentElapsedTime)
            updatedInfo["isPlaying"] = isPlaying

            lastSentElapsedTime = currentElapsedTime
            lastSentIsPlaying = isPlaying
            sendEvent(sink, updatedInfo, throttle: true)
        }
    }

    deinit {
        stopProgressTimer()
        MRMediaRemoteUnregisterForNowPlayingNotifications?()
        if let observer = nowPlayingObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        if let handle = MRMediaRemoteHandle {
            dlclose(handle)
        }
        pendingWorkItem?.cancel()
        pendingWorkItem = nil
        pendingEvent = nil
    }
}
