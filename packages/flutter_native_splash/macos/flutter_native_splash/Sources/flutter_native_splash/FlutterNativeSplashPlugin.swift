import Cocoa
import FlutterMacOS

public class FlutterNativeSplashPlugin: NSObject, FlutterPlugin {
    private var splashView: NSView?
    private var channel: FlutterMethodChannel?
    
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "flutter_native_splash", binaryMessenger: registrar.messenger)
        let instance = FlutterNativeSplashPlugin()
        instance.channel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)
        
        instance.showSplashScreen()
    }
    
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "remove":
            removeSplash()
            result(true)
        case "getPlatformVersion":
            let version = ProcessInfo.processInfo.operatingSystemVersionString
            result(["macOS \(version)"])
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    private func showSplashScreen() {
        guard let window = NSApp.windows.first,
              let contentView = window.contentView else {
            return
        }
        
        applyFullscreenSettings(to: window)
        
        let splashView = NSView()
        splashView.wantsLayer = true
        
        if let layer = splashView.layer {
            let color = getBackgroundColor()
            layer.backgroundColor = color.cgColor
        }
        
        let backgroundImage = NSImageView()
        if let image = getBackgroundImage() {
            backgroundImage.image = image
            backgroundImage.imageScaling = .scaleAxesIndependently
            backgroundImage.frame = contentView.bounds
            backgroundImage.autoresizingMask = [.width, .height]
            splashView.addSubview(backgroundImage)
        }
        
        let stackView = NSStackView()
        stackView.orientation = .vertical
        stackView.alignment = .centerY
        stackView.spacing = 20
        
        let imageView = NSImageView()
        if let appIcon = NSImage(named: "AppIcon") {
            imageView.image = appIcon
            imageView.imageScaling = .scaleProportionallyUpOrDown
            imageView.widthAnchor.constraint(equalToConstant: 128).isActive = true
            imageView.heightAnchor.constraint(equalToConstant: 128).isActive = true
        }
        
        let appName = Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "App"
        let label = NSTextField(labelWithString: appName)
        label.font = NSFont.systemFont(ofSize: 24, weight: .bold)
        label.alignment = .center
        
        let progress = NSProgressIndicator()
        progress.style = .spinning
        progress.controlSize = .regular
        
        stackView.addArrangedSubview(imageView)
        stackView.addArrangedSubview(label)
        stackView.addArrangedSubview(progress)
        
        splashView.addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stackView.centerXAnchor.constraint(equalTo: splashView.centerXAnchor),
            stackView.centerYAnchor.constraint(equalTo: splashView.centerYAnchor),
        ])
        
        splashView.frame = contentView.bounds
        splashView.autoresizingMask = [.width, .height]
        
        contentView.addSubview(splashView, positioned: .above, relativeTo: nil)
        
        self.splashView = splashView
    }
    
    private func applyFullscreenSettings(to window: NSWindow) {
        let isFullscreen = Bundle.main.infoDictionary?["LSUIElement"] as? String == "1"
        
        if isFullscreen {
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.styleMask.insert(.fullSizeContentView)
        }
        
        if let windowWidth = Bundle.main.infoDictionary?["NSWindowWidth"] as? Double {
            window.setContentSize(NSSize(width: windowWidth, height: window.frame.height))
        }
        
        if let windowHeight = Bundle.main.infoDictionary?["NSWindowHeight"] as? Double {
            window.setContentSize(NSSize(width: window.frame.width, height: windowHeight))
        }
        
        if let windowMinimumWidth = Bundle.main.infoDictionary?["NSWindowMinimumWidth"] as? Double {
            window.minSize = NSSize(width: windowMinimumWidth, height: window.minSize.height)
        }
        
        if let windowMinimumHeight = Bundle.main.infoDictionary?["NSWindowMinimumHeight"] as? Double {
            window.minSize = NSSize(width: window.minSize.width, height: windowMinimumHeight)
        }
        
        if let centerWindow = Bundle.main.infoDictionary?["NSCenterWindow"] as? String, centerWindow == "1" {
            window.center()
        }
    }
    
    private func getBackgroundImage() -> NSImage? {
        let isDarkMode = NSApp.effectiveAppearance.name == .darkAqua
        
        if isDarkMode {
            return NSImage(named: "background_dark")
        } else {
            return NSImage(named: "background")
        }
    }
    
    private func getBackgroundColor() -> NSColor {
        if getBackgroundImage() != nil {
            return NSColor.clear
        }
        
        let isDarkMode = NSApp.effectiveAppearance.name == .darkAqua
        
        if isDarkMode {
            if NSImage(named: "background_dark") != nil {
                return NSColor.clear
            }
            return NSColor(red: 0, green: 0.0, blue: 0.0, alpha: 1.0)
        } else {
            return NSColor(red: 1.0, green: 1, blue: 1.0, alpha: 1.0)
        }
    }
    
    private func removeSplash() {
        guard let view = splashView else {
            return
        }
        
        let viewToRemove = view
        splashView = nil
        
        DispatchQueue.main.async {
            viewToRemove.removeFromSuperview()
        }
    }
}
