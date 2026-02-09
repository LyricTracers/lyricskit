import FlutterMacOS
import Cocoa
import Foundation

public class SystemMusicMonitorPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
    private static var instance: SystemMusicMonitorPlugin?
    private var eventSink: FlutterEventSink?
    private var methodChannel: FlutterMethodChannel?
    private var mediaController: MediaController?
    private var lastMusicInfo: [String: Any] = [:]
    private var progressTimer: Timer?
    private var currentMusicInfo: [String: Any]?
    private var lastSentElapsedTime: Double = 0
    private var lastSentIsPlaying: Bool = false
    private var startTime: Date?
    private var pausedElapsedTime: Double = 0
    private let playerQueue = DispatchQueue(label: "com.system_music_monitor.player", qos: .userInitiated)
    private let updateQueue = DispatchQueue(label: "com.system_music_monitor.update", qos: .userInitiated)
    private var lastUpdateTime: Date = Date.distantPast
    private let updateThrottleInterval: TimeInterval = 0.3
    private var pendingEvent: Any?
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
        case "setTime":
            setTime(call, result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func playPause(_ result: @escaping FlutterResult) {
        guard let controller = mediaController else {
            result(FlutterError(code: "NOT_INITIALIZED", message: "MediaController not initialized", details: nil))
            return
        }
        controller.togglePlayPause()
        result(true)
    }

    private func skipToNext(_ result: @escaping FlutterResult) {
        guard let controller = mediaController else {
            result(FlutterError(code: "NOT_INITIALIZED", message: "MediaController not initialized", details: nil))
            return
        }
        controller.nextTrack()
        result(true)
    }

    private func skipToPrevious(_ result: @escaping FlutterResult) {
        guard let controller = mediaController else {
            result(FlutterError(code: "NOT_INITIALIZED", message: "MediaController not initialized", details: nil))
            return
        }
        controller.previousTrack()
        result(true)
    }

    private func setTime(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let controller = mediaController else {
            result(FlutterError(code: "NOT_INITIALIZED", message: "MediaController not initialized", details: nil))
            return
        }
        if let seconds = call.arguments as? Double {
            controller.setTime(seconds: seconds)
        }
        result(true)
    }

    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events

        mediaController = MediaController()
        
        mediaController?.onTrackInfoReceived = { [weak self] trackInfo, userInfo in
            self?.handleTrackInfo(trackInfo)
        }
        
        mediaController?.onPlaybackStateReceived = { [weak self] playbackState in
            self?.handlePlaybackState(playbackState)
        }
        
        mediaController?.onListenerTerminated = { [weak self] in
            self?.handleListenerTerminated()
        }
        
        mediaController?.onDecodingError = { [weak self] error, data in
            self?.handleDecodingError(error, data)
        }

        lastMusicInfo = [:]
        lastSentElapsedTime = 0
        lastSentIsPlaying = false
        startTime = nil
        pausedElapsedTime = 0
        lastUpdateTime = Date.distantPast

        mediaController?.startListening()
        
        mediaController?.updatePlayerState()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.mediaController?.updatePlayerState()
        }

        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        mediaController?.stopListening()
        mediaController = nil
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

    private func handleTrackInfo(_ trackInfo: TrackInfo?) {
        playerQueue.async { [weak self] in
            guard let self = self else { return }

            guard let info = trackInfo else {
                if !self.lastMusicInfo.isEmpty {
                    self.lastMusicInfo = [:]
                    self.currentMusicInfo = nil
                    self.stopProgressTimer()
                    self.sendEvent(nil, throttle: true)
                }
                return
            }

            let title = info.title ?? ""
            let artist = info.artist ?? ""
            let album = info.album ?? ""
            let isPlaying = info.isPlaying ?? false
            
            var duration: Double = 0
            if let durationMicros = info.durationMicros {
                duration = durationMicros / 1_000.0
            }
            
            var elapsedTime: Double = 0
            if let elapsedMicros = info.elapsedTimeMicros {
                elapsedTime = elapsedMicros / 1_000.0
            }

            let currentElapsedTime: Double
            if isPlaying {
                if let timestampMicros = info.timestampEpochMicros {
                    let timestamp = Date(timeIntervalSince1970: timestampMicros / 1_000_000.0)
                    startTime = timestamp.addingTimeInterval(-elapsedTime / 1_000.0)
                } else if elapsedTime > 100 {
                    startTime = Date(timeIntervalSinceNow: -elapsedTime / 1_000.0)
                } else {
                    if startTime == nil {
                        startTime = Date(timeIntervalSinceNow: -max(elapsedTime, self.pausedElapsedTime * 1_000.0) / 1_000.0)
                    }
                }
                
                if let startTime = startTime {
                    currentElapsedTime = Date().timeIntervalSince(startTime) * 1_000.0
                } else {
                    currentElapsedTime = max(elapsedTime, self.pausedElapsedTime * 1_000.0)
                }
            } else {
                self.pausedElapsedTime = elapsedTime / 1_000.0
                currentElapsedTime = elapsedTime
            }

            var result: [String: Any] = [
                "title": title,
                "artist": artist,
                "album": album,
                "duration": duration > 0 ? duration : 0,
                "elapsedTime": max(0, currentElapsedTime),
                "isPlaying": isPlaying,
                "artworkUrl": "",
                "bundleIdentifier": info.bundleIdentifier ?? "",
                "applicationName": info.applicationName ?? "",
            ]

            if let artworkDataBase64 = info.artworkDataBase64, !artworkDataBase64.isEmpty {
                result["artworkUrl"] = "data:\(info.artworkMimeType ?? "image/png");base64,\(artworkDataBase64)"
            }

            let currentInfo: [String: Any] = [
                "title": title,
                "artist": artist,
                "album": album,
                "isPlaying": isPlaying,
            ]

            let hasChanged = self.lastMusicInfo["title"] as? String != title ||
                            self.lastMusicInfo["artist"] as? String != artist ||
                            self.lastMusicInfo["album"] as? String != album ||
                            self.lastMusicInfo["isPlaying"] as? Bool != isPlaying

            if hasChanged {
                self.lastMusicInfo = currentInfo
                self.currentMusicInfo = result
                self.lastSentElapsedTime = currentElapsedTime
                self.lastSentIsPlaying = isPlaying
                self.sendEvent(result, throttle: true)
            } else {
                self.currentMusicInfo = result
            }
            
            if isPlaying {
                self.startProgressTimer()
            } else {
                self.stopProgressTimer()
            }
        }
    }

    private func handlePlaybackState(_ playbackState: Int?) {
        playerQueue.async { [weak self] in
            guard let self = self else { return }
            guard let info = self.currentMusicInfo else {
                return
            }

            let isPlaying = playbackState == 1
            
            if isPlaying != self.lastSentIsPlaying {
                if isPlaying {
                    self.startProgressTimer()
                } else {
                    let currentElapsedTime: Double
                    if let startTime = self.startTime {
                        currentElapsedTime = Date().timeIntervalSince(startTime) * 1_000.0
                    } else {
                        currentElapsedTime = self.pausedElapsedTime * 1_000.0
                    }
                    self.pausedElapsedTime = currentElapsedTime / 1_000.0
                    self.stopProgressTimer()
                }
            }
            
            let currentElapsedTime: Double
            if isPlaying, let startTime = self.startTime {
                currentElapsedTime = Date().timeIntervalSince(startTime) * 1_000.0
            } else {
                currentElapsedTime = self.pausedElapsedTime * 1_000.0
            }

            let elapsedTimeChanged = abs(currentElapsedTime - self.lastSentElapsedTime) > 100

            if elapsedTimeChanged {
                var updatedInfo: [String: Any] = [:]
                for (key, value) in info {
                    updatedInfo[key] = value
                }
                updatedInfo["elapsedTime"] = max(0, currentElapsedTime)
                updatedInfo["isPlaying"] = isPlaying
                self.lastSentElapsedTime = currentElapsedTime
                self.lastSentIsPlaying = isPlaying
                self.sendEvent(updatedInfo, throttle: true)
            }
        }
    }

    private func handleListenerTerminated() {
        let errorInfo: [String: Any] = [
            "title": "",
            "artist": "",
            "album": "",
            "duration": 0,
            "elapsedTime": 0,
            "isPlaying": false,
            "artworkUrl": "",
            "error": "LISTENER_TERMINATED",
            "errorMessage": "MediaRemote listener process was terminated"
        ]
        
        sendEvent(errorInfo, throttle: false)
    }

    private func handleDecodingError(_ error: Error, _ data: Data) {
        print("MediaRemote decoding error: \(error.localizedDescription)")
        if !data.isEmpty {
            let dataString = String(data: data, encoding: .utf8) ?? "Unable to decode as UTF-8"
            print("Failed data: \(dataString.prefix(200))")
        }
    }

    private func sendEvent(_ event: Any?, throttle: Bool = true) {
        guard throttle else {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                guard let sink = self.eventSink else { return }
                sink(event)
                if let eventDict = event as? [String: Any] {
                    let capturedEventDict = eventDict
                    NotificationCenter.default.post(
                        name: NSNotification.Name("com.system_music_monitor.musicInfoDidChange"),
                        object: nil,
                        userInfo: capturedEventDict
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
                self.pendingEvent = event
                
                if self.pendingWorkItem == nil {
                    let workItem = DispatchWorkItem { [weak self] in
                        guard let sink = self?.eventSink else { return }
                        if let pending = self?.pendingEvent {
                            self?.lastUpdateTime = Date()
                            DispatchQueue.main.async {
                                sink(pending)
                                if let eventDict = pending as? [String: Any] {
                                    let capturedEventDict = eventDict
                                    NotificationCenter.default.post(
                                        name: NSNotification.Name("com.system_music_monitor.musicInfoDidChange"),
                                        object: nil,
                                        userInfo: capturedEventDict
                                    )
                                }
                            }
                            self?.pendingEvent = nil
                        }
                        self?.pendingWorkItem = nil
                    }
                    self.pendingWorkItem = workItem
                    let delay = self.updateThrottleInterval - timeSinceLastUpdate
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
                }
            } else {
                self.lastUpdateTime = now
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    guard let sink = self.eventSink else { return }
                    sink(event)
                    if let eventDict = event as? [String: Any] {
                        let capturedEventDict = eventDict
                        NotificationCenter.default.post(
                            name: NSNotification.Name("com.system_music_monitor.musicInfoDidChange"),
                            object: nil,
                            userInfo: capturedEventDict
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
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.progressTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                self?.updateProgress()
            }
        }
    }

    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func updateProgress() {
        guard let info = currentMusicInfo else {
            return
        }

        let isPlaying = info["isPlaying"] as? Bool ?? false
        let currentElapsedTime: Double
        
        if isPlaying, let startTime = startTime {
            currentElapsedTime = Date().timeIntervalSince(startTime) * 1_000.0
        } else {
            currentElapsedTime = pausedElapsedTime * 1_000.0
        }

        let elapsedTimeChanged = abs(currentElapsedTime - lastSentElapsedTime) > 100

        if elapsedTimeChanged {
            var updatedInfo: [String: Any] = [:]
            for (key, value) in info {
                updatedInfo[key] = value
            }
            updatedInfo["elapsedTime"] = max(0, currentElapsedTime)
            updatedInfo["isPlaying"] = isPlaying
            lastSentElapsedTime = currentElapsedTime
            lastSentIsPlaying = isPlaying
            sendEvent(updatedInfo, throttle: true)
        }
    }

    deinit {
        stopProgressTimer()
        pendingWorkItem?.cancel()
        pendingWorkItem = nil
        pendingEvent = nil
    }
}
