import FlutterMacOS
import Cocoa
import MediaPlayer
import Foundation

// MARK: - MediaRemote Private API

private typealias MRMediaRemoteGetNowPlayingInfoFunc = @convention(c) (DispatchQueue, @escaping (CFDictionary?) -> Void) -> Void
private typealias MRMediaRemoteRegisterForNowPlayingNotificationsFunc = @convention(c) (DispatchQueue) -> Void
private typealias MRMediaRemoteUnregisterForNowPlayingNotificationsFunc = @convention(c) () -> Void

// MARK: - Symbol Storage

private var MRMediaRemoteGetNowPlayingInfo: MRMediaRemoteGetNowPlayingInfoFunc?
private var MRMediaRemoteRegisterForNowPlayingNotifications: MRMediaRemoteRegisterForNowPlayingNotificationsFunc?
private var MRMediaRemoteUnregisterForNowPlayingNotifications: MRMediaRemoteUnregisterForNowPlayingNotificationsFunc?

// MARK: - Load MediaRemote

private var MRIsMediaRemoteLoaded = false

private func loadMediaRemote() {
    guard !MRIsMediaRemoteLoaded else { return }
    
    guard let handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY) else {
        return
    }
    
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
    
    dlclose(handle)
    
    MRIsMediaRemoteLoaded = true
}

// MARK: - Notification Names

private let kMRMediaRemoteNowPlayingInfoDidChangeNotification = "kMRMediaRemoteNowPlayingInfoDidChangeNotification"

// MARK: - Keys

private let kMRMediaRemoteNowPlayingInfoTitle = "kMRMediaRemoteNowPlayingInfoTitle"
private let kMRMediaRemoteNowPlayingInfoArtist = "kMRMediaRemoteNowPlayingInfoArtist"
private let kMRMediaRemoteNowPlayingInfoAlbum = "kMRMediaRemoteNowPlayingInfoAlbum"
private let kMRMediaRemoteNowPlayingInfoDuration = "kMRMediaRemoteNowPlayingInfoDuration"
private let kMRMediaRemoteNowPlayingInfoElapsedTime = "kMRMediaRemoteNowPlayingInfoElapsedTime"
private let kMRMediaRemoteNowPlayingInfoTimestamp = "kMRMediaRemoteNowPlayingInfoTimestamp"
private let kMRMediaRemoteNowPlayingInfoPlaybackRate = "kMRMediaRemoteNowPlayingInfoPlaybackRate"
private let kMRMediaRemoteNowPlayingInfoArtworkData = "kMRMediaRemoteNowPlayingInfoArtworkData"

// MARK: - SystemMusicMonitorPlugin

public class SystemMusicMonitorPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
    private static var instance: SystemMusicMonitorPlugin?
    private var eventSink: FlutterEventSink?
    private var nowPlayingObserver: NSObjectProtocol?
    private var lastMusicInfo: [String: Any] = [:]
    private var progressTimer: Timer?
    private var currentMusicInfo: [String: Any]?
    private var lastSentElapsedTime: Double = 0
    private var lastSentIsPlaying: Bool = false
    private var startTime: Date?
    private var pausedElapsedTime: Double = 0
    private var systemPlaybackState: Int = 0
    private let playerQueue = DispatchQueue(label: "com.system_music_monitor.player")

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterEventChannel(
            name: "com.system_music_monitor/music_stream",
            binaryMessenger: registrar.messenger
        )
        let instance = SystemMusicMonitorPlugin()
        SystemMusicMonitorPlugin.instance = instance
        channel.setStreamHandler(instance)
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
        systemPlaybackState = 0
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
        systemPlaybackState = 0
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
                self?.handleNowPlayingInfo(infoDict)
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
                sink(nil)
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
            "elapsedTime": currentElapsedTime > 0 ? currentElapsedTime : 0,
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
            sink(info)
        } else {
            currentMusicInfo = info
        }
        
        if isPlaying {
            startProgressTimer()
        } else {
            stopProgressTimer()
        }
    }

    private func startProgressTimer() {
        stopProgressTimer()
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
        let isPlayingChanged = isPlaying != lastSentIsPlaying

        if elapsedTimeChanged || isPlayingChanged {
            var updatedInfo = info
            updatedInfo["elapsedTime"] = currentElapsedTime
            updatedInfo["isPlaying"] = isPlaying

            if isPlaying {
                lastSentElapsedTime = currentElapsedTime
                lastSentIsPlaying = isPlaying
                sink(updatedInfo)
            } else {
                stopProgressTimer()
                lastSentElapsedTime = currentElapsedTime
                lastSentIsPlaying = false
                sink(updatedInfo)
            }
        }
    }
}
