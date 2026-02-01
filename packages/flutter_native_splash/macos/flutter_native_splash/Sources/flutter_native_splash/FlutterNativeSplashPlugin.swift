import Cocoa
import FlutterMacOS

public class FlutterNativeSplashPlugin: NSObject, FlutterPlugin {
    private var splashView: NSView?
    private var channel: FlutterMethodChannel?
    private var animationTimer: Timer?
    private var animationViews: [NSView] = []
    private var animationStep: Int = 0
    private var animationType: String = "ballGridPulse"
    private var animationColor: NSColor?
    private var backgroundColor: NSColor?
    private var text: String?
    private var textColor: NSColor?
    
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
        
        if let type = Bundle.main.infoDictionary?["NSAnimationType"] as? String {
            animationType = type
        }
        
        if let configAnimationColor = Bundle.main.infoDictionary?["NSAnimationColor"] as? String {
            animationColor = NSColor(hex: configAnimationColor)
        } else {
            animationColor = NSColor.white
        }
        
        let isDarkMode = NSApp.effectiveAppearance.name == .darkAqua
        if let configBackgroundColor = Bundle.main.infoDictionary?["NSBackgroundColor"] as? String {
            backgroundColor = NSColor(hex: configBackgroundColor)
        } else if isDarkMode, let configDarkBackgroundColor = Bundle.main.infoDictionary?["NSDarkBackgroundColor"] as? String {
            backgroundColor = NSColor(hex: configDarkBackgroundColor)
        } else {
            backgroundColor = isDarkMode ? NSColor(red: 0.06, green: 0.06, blue: 0.1, alpha: 1.0) : NSColor(red: 0.1, green: 0.1, blue: 0.18, alpha: 1.0)
        }
        
        if let configText = Bundle.main.infoDictionary?["NSText"] as? String {
            text = configText
        } else {
            text = Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "App"
        }
        
        if let configTextColor = Bundle.main.infoDictionary?["NSTextColor"] as? String {
            textColor = NSColor(hex: configTextColor)
        } else {
            textColor = NSColor.white
        }
        
        applyFullscreenSettings(to: window)
        
        let splashView = NSView()
        splashView.wantsLayer = true
        
        let backgroundImage = NSImageView()
        if let image = getBackgroundImage() {
            backgroundImage.image = image
            backgroundImage.imageScaling = .scaleAxesIndependently
            backgroundImage.frame = contentView.bounds
            backgroundImage.autoresizingMask = [.width, .height]
            splashView.addSubview(backgroundImage)
        } else {
            splashView.layer?.backgroundColor = backgroundColor?.cgColor
        }
        
        let stackView = NSStackView()
        stackView.orientation = .vertical
        stackView.alignment = .centerX
        stackView.spacing = 40
        
        let animationContainer = NSView()
        animationContainer.wantsLayer = true
        animationContainer.translatesAutoresizingMaskIntoConstraints = false
        animationContainer.widthAnchor.constraint(equalToConstant: 120).isActive = true
        animationContainer.heightAnchor.constraint(equalToConstant: 120).isActive = true
        
        createAnimationViews(in: animationContainer)
        let label = NSTextField(labelWithString: text ?? "App")
        label.font = NSFont.systemFont(ofSize: 29, weight: .bold)
        label.alignment = .center
        label.textColor = textColor
        label.translatesAutoresizingMaskIntoConstraints = false
        label.widthAnchor.constraint(greaterThanOrEqualToConstant: 200).isActive = true
        
        stackView.addArrangedSubview(animationContainer)
        stackView.addArrangedSubview(label)
        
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
        
        startAnimation()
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
        
        return backgroundColor ?? NSColor(red: 0.1, green: 0.1, blue: 0.18, alpha: 1.0)
    }
    
    private func removeSplash() {
        guard let view = splashView else {
            return
        }
        
        stopAnimation()
        
        let viewToRemove = view
        splashView = nil
        
        DispatchQueue.main.async {
            viewToRemove.removeFromSuperview()
        }
    }
    
    private func createAnimationViews(in container: NSView) {
        print("Creating animation views for type: \(animationType)")
        animationViews.removeAll()
        
        switch animationType {
        case "ballPulse":
            createBallPulseAnimation(in: container)
        case "ballGridPulse":
            createBallGridPulseAnimation(in: container)
        case "squareSpin":
            createSquareSpinAnimation(in: container)
        case "ballGridBeat":
            createBallGridBeatAnimation(in: container)
        default:
            createBallGridPulseAnimation(in: container)
        }
        print("Created \(animationViews.count) animation views")
    }
    
    private func createBallPulseAnimation(in container: NSView) {
        for _ in 0..<3 {
            let ball = NSView()
            ball.wantsLayer = true
            ball.layer?.backgroundColor = (animationColor ?? NSColor.white).cgColor
            ball.layer?.cornerRadius = 10
            ball.translatesAutoresizingMaskIntoConstraints = false
            ball.widthAnchor.constraint(equalToConstant: 20).isActive = true
            ball.heightAnchor.constraint(equalToConstant: 20).isActive = true
            ball.alphaValue = 0.3
            container.addSubview(ball)
            animationViews.append(ball)
        }
        
        NSLayoutConstraint.activate([
            animationViews[0].centerXAnchor.constraint(equalTo: container.centerXAnchor),
            animationViews[0].centerYAnchor.constraint(equalTo: container.centerYAnchor),
            animationViews[1].centerXAnchor.constraint(equalTo: container.centerXAnchor, constant: -24),
            animationViews[1].centerYAnchor.constraint(equalTo: container.centerYAnchor),
            animationViews[2].centerXAnchor.constraint(equalTo: container.centerXAnchor, constant: 24),
            animationViews[2].centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])
    }
    
    private func createBallGridPulseAnimation(in container: NSView) {
        let positions: [(CGFloat, CGFloat)] = [
            (0, 0), (40, 0), (80, 0),
            (0, 40), (40, 40), (80, 40),
            (0, 80), (40, 80), (80, 80)
        ]
        
        for (x, y) in positions {
            let ball = NSView()
            ball.wantsLayer = true
            ball.layer?.backgroundColor = (animationColor ?? NSColor.white).cgColor
            ball.layer?.cornerRadius = 8
            ball.translatesAutoresizingMaskIntoConstraints = false
            ball.widthAnchor.constraint(equalToConstant: 16).isActive = true
            ball.heightAnchor.constraint(equalToConstant: 16).isActive = true
            ball.alphaValue = 0.3
            container.addSubview(ball)
            animationViews.append(ball)
            
            NSLayoutConstraint.activate([
                ball.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: x + 12),
                ball.topAnchor.constraint(equalTo: container.topAnchor, constant: y + 12),
            ])
        }
    }
    
    private func createSquareSpinAnimation(in container: NSView) {
        let square = NSView()
        square.wantsLayer = true
        square.layer?.backgroundColor = (animationColor ?? NSColor.white).cgColor
        square.layer?.cornerRadius = 4
        square.translatesAutoresizingMaskIntoConstraints = false
        square.widthAnchor.constraint(equalToConstant: 30).isActive = true
        square.heightAnchor.constraint(equalToConstant: 30).isActive = true
        container.addSubview(square)
        animationViews.append(square)
        
        NSLayoutConstraint.activate([
            square.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            square.centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])
    }
    
    private func createBallGridBeatAnimation(in container: NSView) {
        let positions: [(CGFloat, CGFloat)] = [
            (0, 0), (40, 0), (80, 0),
            (0, 40), (40, 40), (80, 40),
            (0, 80), (40, 80), (80, 80)
        ]
        
        for (x, y) in positions {
            let ball = NSView()
            ball.wantsLayer = true
            ball.layer?.backgroundColor = (animationColor ?? NSColor.white).cgColor
            ball.layer?.cornerRadius = 8
            ball.translatesAutoresizingMaskIntoConstraints = false
            ball.widthAnchor.constraint(equalToConstant: 16).isActive = true
            ball.heightAnchor.constraint(equalToConstant: 16).isActive = true
            ball.alphaValue = 0.3
            ball.layer?.setAffineTransform(CGAffineTransform(scaleX: 0.5, y: 0.5))
            container.addSubview(ball)
            animationViews.append(ball)
            
            NSLayoutConstraint.activate([
                ball.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: x + 12),
                ball.topAnchor.constraint(equalTo: container.topAnchor, constant: y + 12),
            ])
        }
    }
    
    private func startAnimation() {
        print("Starting animation: \(animationType)")
        switch animationType {
        case "ballPulse":
            startBallPulseAnimation()
        case "ballGridPulse":
            startBallGridPulseAnimation()
        case "squareSpin":
            startSquareSpinAnimation()
        case "ballGridBeat":
            startBallGridBeatAnimation()
        default:
            startBallGridPulseAnimation()
        }
    }
    
    private func startBallPulseAnimation() {
        for i in 0..<3 {
            let delay = Double(i) * 0.15
            
            let animation = CABasicAnimation(keyPath: "opacity")
            animation.fromValue = 0.3
            animation.toValue = 1.0
            animation.duration = 0.8
            animation.autoreverses = true
            animation.repeatCount = .infinity
            animation.beginTime = CACurrentMediaTime() + delay
            
            animationViews[i].layer?.add(animation, forKey: "opacity")
        }
    }
    
    private func startBallGridPulseAnimation() {
        for i in 0..<animationViews.count {
            let row = i / 3
            let col = i % 3
            let delay = Double(row + col) * 0.1
            
            let animation = CABasicAnimation(keyPath: "opacity")
            animation.fromValue = 0.3
            animation.toValue = 1.0
            animation.duration = 0.6
            animation.autoreverses = true
            animation.repeatCount = .infinity
            animation.beginTime = CACurrentMediaTime() + delay
            
            animationViews[i].layer?.add(animation, forKey: "opacity")
        }
    }
    
    private func startSquareSpinAnimation() {
        let animation = CABasicAnimation(keyPath: "transform.rotation.z")
        animation.fromValue = 0
        animation.toValue = CGFloat.pi * 2
        animation.duration = 1.2
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        
        if let view = animationViews.first {
            view.layer?.add(animation, forKey: "rotation")
        }
    }
    
    private func startBallGridBeatAnimation() {
        for i in 0..<animationViews.count {
            let row = i / 3
            let col = i % 3
            let delay = Double(row + col) * 0.1
            
            let opacityAnimation = CABasicAnimation(keyPath: "opacity")
            opacityAnimation.fromValue = 0.3
            opacityAnimation.toValue = 1.0
            opacityAnimation.duration = 0.6
            opacityAnimation.autoreverses = true
            opacityAnimation.repeatCount = .infinity
            opacityAnimation.beginTime = CACurrentMediaTime() + delay
            
            let scaleAnimation = CABasicAnimation(keyPath: "transform.scale")
            scaleAnimation.fromValue = 0.5
            scaleAnimation.toValue = 1.0
            scaleAnimation.duration = 0.6
            scaleAnimation.autoreverses = true
            scaleAnimation.repeatCount = .infinity
            scaleAnimation.beginTime = CACurrentMediaTime() + delay
            
            animationViews[i].layer?.add(opacityAnimation, forKey: "opacity")
            animationViews[i].layer?.add(scaleAnimation, forKey: "scale")
        }
    }
    
    private func stopAnimation() {
        animationTimer?.invalidate()
        animationTimer = nil
    }
}

extension NSColor {
    convenience init(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        
        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)
        
        let red = CGFloat((rgb & 0xFF0000) >> 16) / 255.0
        let green = CGFloat((rgb & 0x00FF00) >> 8) / 255.0
        let blue = CGFloat(rgb & 0x0000FF) / 255.0
        
        self.init(red: red, green: green, blue: blue, alpha: 1.0)
    }
}
