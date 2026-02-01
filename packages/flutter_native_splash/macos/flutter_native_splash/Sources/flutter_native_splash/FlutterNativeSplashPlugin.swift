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
        
        let splashView = NSView()
        splashView.wantsLayer = true
        if let layer = splashView.layer {
            let color = getBackgroundColor()
            layer.backgroundColor = color.cgColor
        }
        
        let imageView = NSImageView()
        if let image = getBackgroundImage() {
            imageView.image = image
            imageView.imageScaling = .scaleAxesIndependently
            imageView.frame = contentView.bounds
            imageView.autoresizingMask = [.width, .height]
            splashView.addSubview(imageView)
        } else if let appIcon = NSImage(named: "AppIcon") {
            imageView.image = appIcon
            imageView.imageScaling = .scaleProportionallyUpOrDown
        }
        
        let stackView = NSStackView()
        stackView.orientation = .vertical
        stackView.alignment = .centerY
        stackView.spacing = 20
        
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
    
    private func getBackgroundImage() -> NSImage? {
        return NSImage(named: "background")
    }
    
    private func getBackgroundColor() -> NSColor {
        if getBackgroundImage() != nil {
            return NSColor.clear
        }
        
        return NSColor.white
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
