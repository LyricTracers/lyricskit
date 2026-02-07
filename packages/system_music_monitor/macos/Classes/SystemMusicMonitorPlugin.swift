import FlutterMacOS
import Cocoa
import Foundation

public class SystemMusicMonitorPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
    private static var instance: SystemMusicMonitorPlugin?
    private var eventSink: FlutterEventSink?
    private var methodChannel: FlutterMethodChannel?
    private var mediaController: MediaController?
    private var lastMusicInfo: [String: Any]?
    private var progressTimer: Timer?
    private var currentTrackInfo: TrackInfo?
    private var lastSentElapsedTime: Double = 0
    private var lastSentIsPlaying: Bool = false
    private var startTime: Date?
    private var pausedElapsedTime: Double = 0
    private let updateQueue = DispatchQueue(label: "com.system_music_monitor.update", qos: .userInitiated)
    private var lastUpdateTime: Date = Date.distantPast
    private let updateThrottleInterval: TimeInterval = 0.3
    private var pendingEvent: (sink: FlutterEventSink, event: Any?, forceUpdate: Bool)?
    private var pendingWorkItem: DispatchWorkItem?
    
    private let musicInfoNotificationName = Notification.Name("com.system_music_monitor.musicInfoDidChange")
    
    private static let microsToSeconds = 1_000_000.0
    private static let secondsToMillis = 1000.0
    private static let timeChangeThreshold = 100.0
    private static let initialUpdateDelay: TimeInterval = 0.5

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
        case "play":
            play(result)
        case "pause":
            pause(result)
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

    private func play(_ result: @escaping FlutterResult) {
        guard let controller = mediaController else {
            result(FlutterError(code: "NOT_INITIALIZED", message: "MediaController not initialized", details: nil))
            return
        }
        controller.play()
        result(true)
    }

    private func pause(_ result: @escaping FlutterResult) {
        guard let controller = mediaController else {
            result(FlutterError(code: "NOT_INITIALIZED", message: "MediaController not initialized", details: nil))
            return
        }
        controller.pause()
        result(true)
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

        lastMusicInfo = nil
        lastSentElapsedTime = 0
        lastSentIsPlaying = false
        startTime = nil
        pausedElapsedTime = 0
        lastUpdateTime = Date.distantPast

        mediaController?.startListening()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.initialUpdateDelay) { [weak self] in
            self?.mediaController?.updatePlayerState()
        }

        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        mediaController?.stopListening()
        mediaController = nil
        stopProgressTimer()
        eventSink = nil
        lastMusicInfo = nil
        currentTrackInfo = nil
        startTime = nil
        pausedElapsedTime = 0
        lastUpdateTime = Date.distantPast
        pendingEvent = nil
        pendingWorkItem?.cancel()
        pendingWorkItem = nil
        return nil
    }

    private func handleTrackInfo(_ trackInfo: TrackInfo?) {
        guard let sink = eventSink else {
            return
        }

        guard let info = trackInfo else {
            if lastMusicInfo != nil {
                lastMusicInfo = nil
                currentTrackInfo = nil
                stopProgressTimer()
                sendEvent(sink, nil, throttle: true)
            }
            return
        }

        let title = info.title ?? ""
        let artist = info.artist ?? ""
        let album = info.album ?? ""
        let isPlaying = info.isPlaying ?? false
        
        var duration: Double = 0
        if let durationMicros = info.durationMicros {
            duration = durationMicros / Self.microsToSeconds
        }
        
        var elapsedTime: Double = 0
        if let elapsedMicros = info.elapsedTimeMicros {
            elapsedTime = elapsedMicros / Self.microsToSeconds
        }

        let currentElapsedTime: Double
        if isPlaying {
            if elapsedTime > 0 {
                startTime = Date(timeIntervalSinceNow: -elapsedTime)
            } else {
                startTime = nil
            }
            
            if let startTime = startTime {
                currentElapsedTime = Date().timeIntervalSince(startTime)
            } else {
                currentElapsedTime = elapsedTime
            }
        } else {
            pausedElapsedTime = elapsedTime
            currentElapsedTime = elapsedTime
        }

        var result: [String: Any] = [
            "title": title,
            "artist": artist,
            "album": album,
            "duration": duration > 0 ? duration * Self.secondsToMillis : 0,
            "elapsedTime": max(0, currentElapsedTime * Self.secondsToMillis),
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

        let hasChanged = lastMusicInfo?["title"] as? String != title ||
                        lastMusicInfo?["artist"] as? String != artist ||
                        lastMusicInfo?["album"] as? String != album ||
                        lastMusicInfo?["isPlaying"] as? Bool != isPlaying

        if hasChanged {
            lastMusicInfo = currentInfo
            currentTrackInfo = info
            lastSentElapsedTime = currentElapsedTime * Self.secondsToMillis
            lastSentIsPlaying = isPlaying
            sendEvent(sink, result, throttle: true, forceUpdate: true)
        } else {
            currentTrackInfo = info
        }
        
        if isPlaying {
            startProgressTimer()
        } else {
            stopProgressTimer()
        }
    }

    private func handlePlaybackState(_ playbackState: Int?) {
        guard let sink = eventSink, let info = currentTrackInfo else {
            return
        }

        let isPlaying = playbackState == 1
        let currentElapsedTime = calculateCurrentElapsedTime(isPlaying: isPlaying)

        if shouldSendElapsedTimeUpdate(currentElapsedTime) {
            let updatedInfo = buildEventInfo(from: info, isPlaying: isPlaying, elapsedTime: currentElapsedTime)
            lastSentElapsedTime = currentElapsedTime
            lastSentIsPlaying = isPlaying
            sendEvent(sink, updatedInfo, throttle: true)
        }
    }

    private func handleListenerTerminated() {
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
            "error": "LISTENER_TERMINATED",
            "errorMessage": "MediaRemote listener process was terminated"
        ]
        
        sendEvent(sink, errorInfo, throttle: false)
    }

    private func handleDecodingError(_ error: Error, _ data: Data) {
        print("MediaRemote decoding error: \(error.localizedDescription)")
        if !data.isEmpty {
            let dataString = String(data: data, encoding: .utf8) ?? "Unable to decode as UTF-8"
            print("Failed data: \(dataString.prefix(200))")
        }
    }

    private func calculateCurrentElapsedTime(isPlaying: Bool) -> Double {
        if isPlaying, let startTime = startTime {
            return Date().timeIntervalSince(startTime) * Self.secondsToMillis
        } else {
            return pausedElapsedTime
        }
    }

    private func shouldSendElapsedTimeUpdate(_ currentElapsedTime: Double) -> Bool {
        return abs(currentElapsedTime - lastSentElapsedTime) > Self.timeChangeThreshold
    }

    private func buildEventInfo(from info: TrackInfo, isPlaying: Bool, elapsedTime: Double) -> [String: Any] {
        var result: [String: Any] = [
            "title": info.title ?? "",
            "artist": info.artist ?? "",
            "album": info.album ?? "",
            "duration": (info.durationMicros ?? 0) / Self.microsToSeconds * Self.secondsToMillis,
            "elapsedTime": max(0, elapsedTime),
            "isPlaying": isPlaying,
            "artworkUrl": "",
            "bundleIdentifier": info.bundleIdentifier ?? "",
            "applicationName": info.applicationName ?? "",
        ]

        if let artworkDataBase64 = info.artworkDataBase64, !artworkDataBase64.isEmpty {
            result["artworkUrl"] = "data:\(info.artworkMimeType ?? "image/png");base64,\(artworkDataBase64)"
        }

        return result
    }

    private func sendEvent(_ sink: @escaping FlutterEventSink, _ event: Any?, throttle: Bool = true, forceUpdate: Bool = false) {
        guard throttle else {
            DispatchQueue.main.async {
                sink(event)
                if let eventDict = event as? [String: Any] {
                    var userInfo = eventDict
                    userInfo["forceUpdate"] = forceUpdate
                    NotificationCenter.default.post(name: self.musicInfoNotificationName, object: nil, userInfo: userInfo)
                }
            }
            return
        }
        
        updateQueue.async { [weak self] in
            guard let self = self else { return }
            
            let now = Date()
            let timeSinceLastUpdate = now.timeIntervalSince(self.lastUpdateTime)
            
            if timeSinceLastUpdate < self.updateThrottleInterval {
                self.pendingEvent = (sink, event, forceUpdate)
                
                if self.pendingWorkItem == nil {
                    let workItem = DispatchWorkItem { [weak self] in
                        guard let self = self else { return }
                        if let pending = self.pendingEvent {
                            self.lastUpdateTime = Date()
                            DispatchQueue.main.async {
                                pending.sink(pending.event)
                                if let eventDict = pending.event as? [String: Any] {
                                    var userInfo = eventDict
                                    userInfo["forceUpdate"] = pending.forceUpdate
                                    NotificationCenter.default.post(name: self.musicInfoNotificationName, object: nil, userInfo: userInfo)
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
                        var userInfo = eventDict
                        userInfo["forceUpdate"] = forceUpdate
                        NotificationCenter.default.post(name: self.musicInfoNotificationName, object: nil, userInfo: userInfo)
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
              let info = currentTrackInfo else {
            return
        }

        let isPlaying = info.isPlaying ?? false
        let currentElapsedTime = calculateCurrentElapsedTime(isPlaying: isPlaying)

        if shouldSendElapsedTimeUpdate(currentElapsedTime) {
            let updatedInfo = buildEventInfo(from: info, isPlaying: isPlaying, elapsedTime: currentElapsedTime)
            lastSentElapsedTime = currentElapsedTime
            lastSentIsPlaying = isPlaying
            sendEvent(sink, updatedInfo, throttle: true)
        }
    }

    deinit {
        stopProgressTimer()
        mediaController?.stopListening()
        mediaController = nil
        pendingWorkItem?.cancel()
        pendingWorkItem = nil
        pendingEvent = nil
    }
}
