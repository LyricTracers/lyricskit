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
        print("Failed to load MediaRemote framework")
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
    print("MediaRemote loaded successfully")
}

// MARK: - Notification Names

private let kMRMediaRemoteNowPlayingInfoDidChangeNotification = "kMRMediaRemoteNowPlayingInfoDidChangeNotification"

// MARK: - Keys

private let kMRMediaRemoteNowPlayingInfoTitle = "kMRMediaRemoteNowPlayingInfoTitle"
private let kMRMediaRemoteNowPlayingInfoArtist = "kMRMediaRemoteNowPlayingInfoArtist"
private let kMRMediaRemoteNowPlayingInfoAlbum = "kMRMediaRemoteNowPlayingInfoAlbum"
private let kMRMediaRemoteNowPlayingInfoDuration = "kMRMediaRemoteNowPlayingInfoDuration"
private let kMRMediaRemoteNowPlayingInfoArtworkData = "kMRMediaRemoteNowPlayingInfoArtworkData"

// MARK: - SystemMusicMonitorPlugin

public class SystemMusicMonitorPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
    private static var instance: SystemMusicMonitorPlugin?
    private var eventSink: FlutterEventSink?
    private var nowPlayingObserver: NSObjectProtocol?
    private var lastMusicInfo: [String: String] = [:]
    private let playerQueue = DispatchQueue(label: "com.system_music_monitor.player")

    public static func register(with registrar: FlutterPluginRegistrar) {
        print("SystemMusicMonitorPlugin.register called")
        let channel = FlutterEventChannel(
            name: "com.system_music_monitor/music_stream",
            binaryMessenger: registrar.messenger
        )
        let instance = SystemMusicMonitorPlugin()
        SystemMusicMonitorPlugin.instance = instance
        channel.setStreamHandler(instance)
        print("SystemMusicMonitorPlugin registered")
    }

    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        print("onListen called")
        self.eventSink = events

        loadMediaRemote()

        guard MRIsMediaRemoteLoaded else {
            print("MediaRemote is not available")
            return FlutterError(code: "UNAVAILABLE", message: "MediaRemote framework is not available", details: nil)
        }

        registerNotificationObserver()
        
        print("Fetching now playing info...")
        lastMusicInfo = [:]
        fetchNowPlayingInfo()

        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        print("onCancel called")
        unregisterNotificationObserver()
        eventSink = nil
        lastMusicInfo = [:]
        print("onCancel completed")
        return nil
    }

    private func registerNotificationObserver() {
        if nowPlayingObserver != nil {
            print("Notification observer already registered, skipping")
            return
        }

        print("Registering notification observer")
        MRMediaRemoteRegisterForNowPlayingNotifications?(playerQueue)
        
        nowPlayingObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name(kMRMediaRemoteNowPlayingInfoDidChangeNotification),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            print("Notification received")
            self?.fetchNowPlayingInfo()
        }
        
        print("Notification observer registered")
    }

    private func unregisterNotificationObserver() {
        if let observer = nowPlayingObserver {
            NotificationCenter.default.removeObserver(observer)
            nowPlayingObserver = nil
            print("Removed notification observer")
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
            print("eventSink is nil, cannot send data")
            return
        }

        guard let dict = infoDict as? [String: Any] else {
            print("infoDict is nil or not a dictionary")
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

        var info: [String: Any] = [
            "title": title,
            "artist": artist,
            "album": album,
            "duration": duration,
            "artworkUrl": "",
        ]

        if let artworkData = dict[kMRMediaRemoteNowPlayingInfoArtworkData] as? Data {
            let base64 = artworkData.base64EncodedString(options: [])
            info["artworkUrl"] = "data:image/png;base64,\(base64)"
        }

        let currentInfo = [
            "title": title,
            "artist": artist,
            "album": album,
        ]

        if currentInfo != lastMusicInfo {
            lastMusicInfo = currentInfo
            print("Sending music info to Dart: \(title) - \(artist)")
            sink(info)
        } else {
            print("Music info unchanged, not sending")
        }
    }
}
