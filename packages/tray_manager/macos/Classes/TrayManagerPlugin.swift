import Cocoa
import FlutterMacOS

let kEventOnTrayIconMouseDown = "onTrayIconMouseDown"
let kEventOnTrayIconMouseUp = "onTrayIconMouseUp"
let kEventOnTrayIconRightMouseDown = "onTrayIconRightMouseDown"
let kEventOnTrayIconRightMouseUp = "onTrayIconRightMouseUp"
let kEventOnTrayMenuItemClick = "onTrayMenuItemClick"
let kEventOnMusicPlayerPlayPause = "onMusicPlayerPlayPause"
let kEventOnMusicPlayerPrevious = "onMusicPlayerPrevious"
let kEventOnMusicPlayerNext = "onMusicPlayerNext"
let kEventOnMusicPlayerFullscreen = "onMusicPlayerFullscreen"
let kEventOnMusicPlayerQuit = "onMusicPlayerQuit"

extension NSRect {
    var topLeft: CGPoint {
        set {
            guard let screenFrameRect = NSScreen.main?.frame else { return }
            origin.x = newValue.x
            origin.y = screenFrameRect.height - newValue.y - size.height
        }
        get {
            guard let screenFrameRect = NSScreen.main?.frame else { return .zero }
            return CGPoint(x: origin.x, y: screenFrameRect.height - origin.y - size.height)
        }
    }
}

public class TrayManagerPlugin: NSObject, FlutterPlugin, NSMenuDelegate {
    var channel: FlutterMethodChannel!
    
    var trayIcon: TrayIcon?
    var trayMenu: TrayMenu?
    var popover: NSPopover?
    var popoverContentViewController: PopoverContentViewController?
    var isPopoverShown: Bool = false
    private var musicInfoObserver: NSObjectProtocol?
    
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "tray_manager", binaryMessenger: registrar.messenger)
        let instance = TrayManagerPlugin()
        instance.channel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)
    }
    
    private func setupMusicInfoObserver() {
        if musicInfoObserver != nil {
            return
        }
        
        musicInfoObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name("com.system_music_monitor.musicInfoDidChange"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                  let userInfo = notification.userInfo as? [String: Any] else {
                return
            }
            
            let forceUpdate = userInfo["forceUpdate"] as? Bool ?? false
            
            if self.isPopoverShown || forceUpdate {
                self.updatePopoverFromMusicInfo(userInfo)
            }
        }
    }
    
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "destroy":
            destroy(call, result: result)
            break
        case "getBounds":
            getBounds(call, result: result)
            break
        case "setIcon":
            setIcon(call, result: result)
            break
        case "removeIcon":
            removeIcon(call, result: result)
            break
        case "setIconPosition":
            setIconPosition(call, result: result)
            break
        case "setToolTip":
            setToolTip(call, result: result)
            break
        case "setTitle":
            setTitle(call, result: result)
            break
        case "setMarqueeLabel":
            setMarqueeLabel(call, result: result)
            break
        case "setFontSize":
            setFontSize(call, result: result)
            break
        case "setMarqueeLoop":
            setMarqueeLoop(call, result: result)
            break
        case "setContextMenu":
            setContextMenu(call, result: result)
            break
        case "popUpContextMenu":
            popUpContextMenu(call, result: result)
            break
        case "setMusicPlayerPopover":
            setMusicPlayerPopover(call, result: result)
            break
        case "popUpMusicPlayerPopover":
            popUpMusicPlayerPopover(call, result: result)
            break
        case "updateMusicPlayerArtwork":
            updateMusicPlayerArtwork(call, result: result)
            break
        case "updateMusicPlayerInfo":
            updateMusicPlayerInfo(call, result: result)
            break
        case "updateMusicPlayerProgress":
            updateMusicPlayerProgress(call, result: result)
            break
        case "updateMusicPlayerPlayState":
            updateMusicPlayerPlayState(call, result: result)
            break
        case "getIsPopoverShown":
            getIsPopoverShown(call, result: result)
            break
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    public func destroy(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        trayIcon?.removeImage()
        if let statusItem = trayIcon?.statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }
        trayIcon = nil
        trayMenu = nil
        result(true)
    }
    
    public func getBounds(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let frame = trayIcon?.statusItem?.button?.window?.frame else {
            result(nil)
            return
        }
        
        let resultData: NSDictionary = [
            "x": frame.topLeft.x,
            "y": frame.topLeft.y,
            "width": frame.size.width,
            "height": frame.size.height,
        ]
        result(resultData)
    }
    
    public func setIcon(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let base64Icon = args["base64Icon"] as? String,
              let isTemplate = args["isTemplate"] as? Bool,
              let iconPosition = args["iconPosition"] as? String,
              let iconSize = args["iconSize"] as? Int else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        guard let imageData = Data(base64Encoded: base64Icon, options: .ignoreUnknownCharacters),
              let image = NSImage(data: imageData) else {
            result(FlutterError(code: "INVALID_IMAGE", message: "Failed to create image from base64", details: nil))
            return
        }
        
        image.size = NSSize(width: iconSize, height: iconSize)
        image.isTemplate = isTemplate
        
        ensureTrayIcon()
        trayIcon?.setImage(image, iconPosition)
        
        result(true)
    }
    
    private func ensureTrayIcon() {
        if trayIcon == nil {
            trayIcon = TrayIcon()
            trayIcon?.onTrayIconMouseDown = { [weak self] in
                self?.channel.invokeMethod(kEventOnTrayIconMouseDown, arguments: nil, result: nil)
            }
            trayIcon?.onTrayIconMouseUp = { [weak self] in
                self?.channel.invokeMethod(kEventOnTrayIconMouseUp, arguments: nil, result: nil)
            }
            trayIcon?.onTrayIconRightMouseDown = { [weak self] in
                self?.channel.invokeMethod(kEventOnTrayIconRightMouseDown, arguments: nil, result: nil)
            }
            trayIcon?.onTrayIconRightMouseUp = { [weak self] in
                self?.channel.invokeMethod(kEventOnTrayIconRightMouseUp, arguments: nil, result: nil)
            }
        }
    }
    
    public func removeIcon(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        ensureTrayIcon()
        trayIcon?.removeImage()
        result(true)
    }
    
    public func setIconPosition(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let iconPosition = args["iconPosition"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        ensureTrayIcon()
        trayIcon?.setImagePosition(iconPosition)
        result(true)
    }
    
    public func setToolTip(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let toolTip = args["toolTip"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        ensureTrayIcon()
        trayIcon?.setToolTip(toolTip)
        result(true)
    }
    
    public func setTitle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let title = args["title"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        ensureTrayIcon()
        trayIcon?.setTitle(title)
        result(true)
    }
    
    public func setMarqueeLabel(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let label = args["label"] as? String,
              let width = args["width"] as? Double else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        ensureTrayIcon()
        trayIcon?.setMarqueeLabel(label, width: width)
        result(true)
    }
    
    public func setFontSize(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let fontSize = args["fontSize"] as? Double else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        ensureTrayIcon()
        trayIcon?.setFontSize(fontSize)
        result(true)
    }
    
    public func setMarqueeLoop(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let loop = args["loop"] as? Bool else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        ensureTrayIcon()
        trayIcon?.setMarqueeLoop(loop)
        result(true)
    }
    
    public func setContextMenu(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let menuDict = args["menu"] as? [String: Any] else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        trayMenu = TrayMenu(menuDict)
        trayMenu?.onMenuItemClick = { [weak self] (menuItem: NSMenuItem) in
            guard let strongSelf = self else { return }
            let clickArgs: NSDictionary = [
                "id": menuItem.tag,
            ]
            strongSelf.channel.invokeMethod(kEventOnTrayMenuItemClick, arguments: clickArgs, result: nil)
        }
        trayMenu?.delegate = self
        
        ensureTrayIcon()
        trayIcon?.setMenu(trayMenu)
        
        result(true)
    }
    
    public func popUpContextMenu(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        if let trayIcon = trayIcon, let trayMenu = trayMenu {
            trayIcon.statusItem?.menu = trayMenu
            trayIcon.statusItem?.button?.performClick(trayIcon)
        }
        result(true)
    }
    
    public func setMusicPlayerPopover(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        ensureTrayIcon()
        
        if popover == nil {
            popover = NSPopover()
            popover?.behavior = .transient
            popover?.animates = true
            popover?.appearance = NSAppearance(named: .aqua)
        }
        
        if popoverContentViewController == nil {
            popoverContentViewController = PopoverContentViewController()
            
            popoverContentViewController?.setOnPlayPause { [weak self] in
                self?.channel.invokeMethod(kEventOnMusicPlayerPlayPause, arguments: nil, result: nil)
            }
            
            popoverContentViewController?.setOnPrevious { [weak self] in
                self?.channel.invokeMethod(kEventOnMusicPlayerPrevious, arguments: nil, result: nil)
            }
            
            popoverContentViewController?.setOnNext { [weak self] in
                self?.channel.invokeMethod(kEventOnMusicPlayerNext, arguments: nil, result: nil)
            }
            
            popoverContentViewController?.setOnFullscreen { [weak self] in
                self?.channel.invokeMethod(kEventOnMusicPlayerFullscreen, arguments: nil, result: nil)
            }
            
            popoverContentViewController?.setOnQuit { [weak self] in
                self?.channel.invokeMethod(kEventOnMusicPlayerQuit, arguments: nil, result: nil)
            }
        }
        
        popover?.contentViewController = popoverContentViewController
        popover?.contentSize = NSSize(width: 360, height: 250)
        popover?.contentViewController?.view.layer?.backgroundColor = .clear
        popover?.contentViewController?.view.layer?.cornerRadius = 12
        popover?.contentViewController?.view.layer?.masksToBounds = true
        
        trayIcon?.onPopoverShow = { [weak self] in
            self?.isPopoverShown = true
        }
        
        trayIcon?.onPopoverClose = { [weak self] in
            self?.isPopoverShown = false
        }
        
        trayIcon?.setPopover(popover)
        trayIcon?.setMenu(trayMenu)
        
        setupMusicInfoObserver()
        
        result(true)
    }
    
    public func popUpMusicPlayerPopover(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        trayIcon?.popUpPopover()
        result(true)
    }
    
    public func updateMusicPlayerArtwork(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard isPopoverShown else {
            result(true)
            return
        }
        
        guard let args = call.arguments as? [String: Any],
              let base64Artwork = args["base64Artwork"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        guard let imageData = Data(base64Encoded: base64Artwork, options: .ignoreUnknownCharacters),
              let image = NSImage(data: imageData) else {
            result(FlutterError(code: "INVALID_IMAGE", message: "Failed to create image from base64", details: nil))
            return
        }
        
        popoverContentViewController?.setArtwork(image)
        result(true)
    }
    
    public func updateMusicPlayerInfo(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard isPopoverShown else {
            result(true)
            return
        }
        
        guard let args = call.arguments as? [String: Any],
              let title = args["title"] as? String,
              let artist = args["artist"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        popoverContentViewController?.setTitle(title)
        popoverContentViewController?.setArtist(artist)
        result(true)
    }
    
    public func updateMusicPlayerProgress(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard isPopoverShown else {
            result(true)
            return
        }
        
        guard let args = call.arguments as? [String: Any],
              let currentTime = args["currentTime"] as? Double,
              let totalTime = args["totalTime"] as? Double else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        popoverContentViewController?.setCurrentTime(currentTime)
        popoverContentViewController?.setTotalTime(totalTime)
        popoverContentViewController?.setProgress(currentTime)
        result(true)
    }
    
    public func updateMusicPlayerPlayState(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard isPopoverShown else {
            result(true)
            return
        }
        
        guard let args = call.arguments as? [String: Any],
              let isPlaying = args["isPlaying"] as? Bool else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
            return
        }
        
        popoverContentViewController?.setPlayState(isPlaying)
        result(true)
    }
    
    private func updatePopoverFromMusicInfo(_ userInfo: [String: Any]) {
        let title = userInfo["title"] as? String ?? ""
        let artist = userInfo["artist"] as? String ?? ""
        let elapsedTime = (userInfo["elapsedTime"] as? Double ?? 0) / 1000
        let duration = (userInfo["duration"] as? Double ?? 0) / 1000
        let isPlaying = userInfo["isPlaying"] as? Bool ?? false
        let artworkUrl = userInfo["artworkUrl"] as? String
        
        popoverContentViewController?.setTitle(title)
        popoverContentViewController?.setArtist(artist)
        popoverContentViewController?.setCurrentTime(elapsedTime)
        popoverContentViewController?.setTotalTime(duration)
        popoverContentViewController?.setPlayState(isPlaying)
        
        if duration > 0 {
            let progress = elapsedTime / duration
            popoverContentViewController?.setProgress(progress)
        }
        
        if let artworkUrl = artworkUrl, !artworkUrl.isEmpty {
            let components = artworkUrl.split(separator: ",", maxSplits: 1)
            if components.count > 1 {
                let base64Data = String(components[1])
                if let imageData = Data(base64Encoded: base64Data, options: .ignoreUnknownCharacters),
                   let image = NSImage(data: imageData) {
                    popoverContentViewController?.setArtwork(image)
                }
            }
        }
    }
    
    public func getIsPopoverShown(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        result(trayIcon?.getIsPopoverShown() ?? false)
    }
    
    deinit {
        if let observer = musicInfoObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }
    
    // NSMenuDelegate
    
    public func menuDidClose(_ menu: NSMenu) {
        trayIcon?.statusItem?.menu = nil
    }
}
