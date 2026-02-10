//
//  TrayIcon.swift
//  tray_manager
//
//  Created by Lijy91 on 2022/5/15.
//

import Cocoa

class MarqueeTextField: NSView {
    private var textLayer: CATextLayer?
    private var scrollAnimation: CABasicAnimation?
    private var scrollSpeed: CGFloat = 30.0
    private var isScrolling: Bool = false
    private var fadeLength: CGFloat = 0
    private var animationDelay: CGFloat = 0
    private var originalText: String = ""
    private var currentFontSize: CGFloat = 12
    private var shouldLoop: Bool = false
    
    enum SpeedMode {
        case rate(CGFloat)
        case duration(CGFloat)
    }
    
    private var speedMode: SpeedMode = .rate(30.0)
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    private func setupView() {
        wantsLayer = true
        layer?.masksToBounds = true
        // layer?.backgroundColor = NSColor.red.withAlphaComponent(0.3).cgColor
    }
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        return nil
    }
    
    func setScrollingText(_ text: String, speed: CGFloat = 30.0, fadeLength: CGFloat = 0, delay: CGFloat = 0) {
        let isNewText = originalText != text
        let speedChanged = scrollSpeed != speed
        let fadeLengthChanged = self.fadeLength != fadeLength
        let delayChanged = animationDelay != delay
        let hasChanges = isNewText || speedChanged || fadeLengthChanged || delayChanged
        
        originalText = text
        scrollSpeed = speed
        self.fadeLength = fadeLength
        animationDelay = delay
        speedMode = .rate(speed)
        
        if isNewText && textLayer != nil {
            fadeOutAndSetupTextLayer()
        } else if hasChanges {
            setupTextLayer()
            
            let textWidth = originalText.size(withAttributes: [.font: NSFont.systemFont(ofSize: currentFontSize)]).width
            let viewWidth = bounds.width
            let statusBarHeight = NSStatusBar.system.thickness
            
            if textWidth <= viewWidth {
                if isScrolling {
                    stopScrolling()
                    isScrolling = false
                }
                textLayer?.position = CGPoint(x: viewWidth / 2, y: statusBarHeight / 2)
                textLayer?.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            } else {
                if !isScrolling {
                    isScrolling = true
                    textLayer?.position = CGPoint(x: 0, y: statusBarHeight / 2)
                    textLayer?.anchorPoint = CGPoint(x: 0, y: 0.5)
                    startScrolling()
                } else if speedChanged || delayChanged {
                    stopScrolling()
                    startScrolling()
                }
            }
        }
    }
    
    private func fadeOutAndSetupTextLayer() {
        guard let textLayer = textLayer else {
            setupTextLayer()
            return
        }
        
        let fadeOutAnimation = CABasicAnimation(keyPath: "opacity")
        fadeOutAnimation.fromValue = 1.0
        fadeOutAnimation.toValue = 0.0
        fadeOutAnimation.duration = 0.2
        fadeOutAnimation.fillMode = .forwards
        fadeOutAnimation.isRemovedOnCompletion = false
        
        CATransaction.begin()
        CATransaction.setCompletionBlock {
            self.setupTextLayer()
            
            let textWidth = self.originalText.size(withAttributes: [.font: NSFont.systemFont(ofSize: self.currentFontSize)]).width
            let viewWidth = self.bounds.width
            let statusBarHeight = NSStatusBar.system.thickness
            
            if textWidth <= viewWidth {
                self.stopScrolling()
                self.isScrolling = false
                self.textLayer?.position = CGPoint(x: viewWidth / 2, y: statusBarHeight / 2)
                self.textLayer?.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            } else {
                self.isScrolling = true
                self.textLayer?.position = CGPoint(x: 0, y: statusBarHeight / 2)
                self.textLayer?.anchorPoint = CGPoint(x: 0, y: 0.5)
                self.startScrolling()
            }
            
            self.fadeIn()
        }
        textLayer.add(fadeOutAnimation, forKey: "fadeOut")
        CATransaction.commit()
    }
    
    private func fadeIn() {
        guard let textLayer = textLayer else { return }
        
        textLayer.opacity = 0.0
        
        let fadeInAnimation = CABasicAnimation(keyPath: "opacity")
        fadeInAnimation.fromValue = 0.0
        fadeInAnimation.toValue = 1.0
        fadeInAnimation.duration = 0.2
        fadeInAnimation.fillMode = .forwards
        fadeInAnimation.isRemovedOnCompletion = false
        
        textLayer.add(fadeInAnimation, forKey: "fadeIn")
    }
    
    private func setupTextLayer() {
        if textLayer == nil {
            let layer = CATextLayer()
            layer.font = NSFont.systemFont(ofSize: currentFontSize)
            layer.fontSize = currentFontSize
            layer.foregroundColor = NSColor.labelColor.cgColor
            layer.alignmentMode = .left
            layer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
            // layer.backgroundColor = NSColor.blue.withAlphaComponent(0.3).cgColor
            
            self.layer?.addSublayer(layer)
            textLayer = layer
        }
        
        textLayer?.string = originalText
        
        let textWidth = originalText.size(withAttributes: [.font: NSFont.systemFont(ofSize: currentFontSize)]).width
        let statusBarHeight = NSStatusBar.system.thickness
        let font = NSFont.systemFont(ofSize: currentFontSize)
        let textHeight = font.ascender - font.descender
        let yOffset = (statusBarHeight - textHeight) / 2 + font.descender
        
        textLayer?.frame = CGRect(x: 0, y: yOffset, width: textWidth, height: textHeight)
        
        setupMaskLayer()
    }
    
    private func setupMaskLayer() {
        self.layer?.mask = nil
        
        guard fadeLength > 0 else { return }
        
        let mask = CAGradientLayer()
        mask.frame = bounds
        mask.colors = [
            NSColor.black.withAlphaComponent(0).cgColor,
            NSColor.black.cgColor,
            NSColor.black.cgColor,
            NSColor.black.withAlphaComponent(0).cgColor
        ]
        
        let fadeFraction = min(fadeLength / bounds.width, 0.5)
        mask.locations = [0, fadeFraction, 1 - fadeFraction, 1] as [NSNumber]
        
        self.layer?.mask = mask
    }
    
    private func startScrolling() {
        guard let textLayer = textLayer else { return }
        
        let textWidth = originalText.size(withAttributes: [.font: NSFont.systemFont(ofSize: currentFontSize)]).width
        let viewWidth = bounds.width
        let scrollDistance = textWidth - viewWidth
        
        let animationDuration: CGFloat
        switch speedMode {
        case .rate(let rate):
            animationDuration = scrollDistance / rate
        case .duration(let duration):
            animationDuration = duration
        }
        
        let animation = CABasicAnimation(keyPath: "position.x")
        animation.fromValue = 0
        animation.toValue = -scrollDistance
        animation.duration = CFTimeInterval(animationDuration)
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        animation.beginTime = CACurrentMediaTime() + CFTimeInterval(animationDelay)
        
        if shouldLoop {
            animation.repeatCount = .infinity
            animation.autoreverses = false
        } else {
            animation.repeatCount = 1
            animation.fillMode = .forwards
            animation.isRemovedOnCompletion = false
        }
        
        textLayer.add(animation, forKey: "scrollAnimation")
        scrollAnimation = animation
    }
    
    private func stopScrolling() {
        textLayer?.removeAllAnimations()
        textLayer?.speed = 1
        scrollAnimation = nil
    }
    
    func setFontSize(_ fontSize: CGFloat) {
        currentFontSize = fontSize
        if let textLayer = textLayer {
            textLayer.fontSize = fontSize
            textLayer.font = NSFont.systemFont(ofSize: fontSize)
            
            let textWidth = originalText.size(withAttributes: [.font: NSFont.systemFont(ofSize: fontSize)]).width
            let viewWidth = bounds.width
            let statusBarHeight = NSStatusBar.system.thickness
            let font = NSFont.systemFont(ofSize: fontSize)
            let textHeight = font.ascender - font.descender
            let yOffset = (statusBarHeight - textHeight) / 2 + font.descender
            
            textLayer.frame = CGRect(x: 0, y: yOffset, width: textWidth, height: textHeight)
            
            setupMaskLayer()
            
            if isScrolling {
                stopScrolling()
            }
            
            if textWidth <= viewWidth {
                isScrolling = false
                textLayer.position = CGPoint(x: viewWidth / 2, y: statusBarHeight / 2)
                textLayer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            } else {
                isScrolling = true
                textLayer.position = CGPoint(x: 0, y: statusBarHeight / 2)
                textLayer.anchorPoint = CGPoint(x: 0, y: 0.5)
                startScrolling()
            }
        }
    }
    
    func setSpeed(_ speed: CGFloat) {
        scrollSpeed = speed
        speedMode = .rate(speed)
        if isScrolling {
            stopScrolling()
            startScrolling()
        }
    }
    
    func setFadeLength(_ length: CGFloat) {
        fadeLength = length
        setupMaskLayer()
    }
    
    func setAnimationDelay(_ delay: CGFloat) {
        animationDelay = delay
        if isScrolling {
            stopScrolling()
            startScrolling()
        }
    }
    
    func pauseScrolling() {
        textLayer?.speed = 0
    }
    
    func resumeScrolling() {
        textLayer?.speed = 1
    }
    
    func setShouldLoop(_ loop: Bool) {
        shouldLoop = loop
        if isScrolling {
            stopScrolling()
            startScrolling()
        }
    }
}

public class TrayIcon: NSView, NSPopoverDelegate, NSMenuDelegate {
    public var onTrayIconMouseDown:(() -> Void)?
    public var onTrayIconMouseUp:(() -> Void)?
    public var onTrayIconRightMouseDown:(() -> Void)?
    public var onTrayIconRightMouseUp:(() -> Void)?
    public var onPopoverShow:(() -> Void)?
    public var onPopoverClose:(() -> Void)?
    
    var statusItem: NSStatusItem?
    
    private var marqueeTextField: MarqueeTextField?
    private var currentFontSize: CGFloat = 12
    private var useMarqueeMode: Bool = false
    private var popover: NSPopover?
    private var trayMenu: NSMenu?
    private var isPopoverShown: Bool = false
    
    public init() {
        super.init(frame: NSRect.zero)
        statusItem = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        statusItem?.button?.addSubview(self)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public func setImage(_ image: NSImage, _ imagePosition: String) {
        if let button = statusItem?.button {
            if useMarqueeMode {
                marqueeTextField?.removeFromSuperview()
                marqueeTextField = nil
                useMarqueeMode = false
            }
            if self.superview == nil {
                button.addSubview(self)
            }
            button.image = image
            button.imagePosition = imagePosition == "right" ? NSControl.ImagePosition.imageRight : NSControl.ImagePosition.imageLeft
            self.frame = button.frame
            statusItem?.length = NSStatusItem.variableLength
            button.alignment = imagePosition == "right" ? .right : .left
        }
    }
    
    public func setImagePosition(_ imagePosition: String) {
        if let button = statusItem?.button {
            button.imagePosition = imagePosition == "right" ? NSControl.ImagePosition.imageRight : NSControl.ImagePosition.imageLeft
            if self.superview != nil {
                self.frame = button.frame
            }
        }
    }
    
    public func removeImage() {
        statusItem?.button?.image = nil
        if self.superview == nil {
            statusItem?.button?.addSubview(self)
            self.frame = statusItem!.button!.frame
        }
    }
    
    public func setTitle(_ title: String) {
        if let button = statusItem?.button {
            if useMarqueeMode {
                marqueeTextField?.removeFromSuperview()
                marqueeTextField = nil
                useMarqueeMode = false
            }
            
            button.title = title
            button.font = NSFont.systemFont(ofSize: currentFontSize)
        }
    }
    
    public func setMarqueeLabel(_ label: String, width: CGFloat = 200) {
        if let button = statusItem?.button {
            if !useMarqueeMode {
                useMarqueeMode = true
                button.title = ""
                button.image = nil
                
                if self.superview == nil {
                    button.addSubview(self)
                }
            }
            
            statusItem?.length = width
            self.frame = button.frame
            
            if marqueeTextField == nil {
                let textField = MarqueeTextField(frame: self.bounds)
                self.addSubview(textField)
                marqueeTextField = textField
                marqueeTextField?.setFontSize(currentFontSize)
            }
            
            marqueeTextField?.frame = self.bounds
            marqueeTextField?.setScrollingText(label, speed: 30.0, fadeLength: 0, delay: 1.0)
        }
    }
    
    public func setFontSize(_ fontSize: CGFloat) {
        currentFontSize = fontSize
        
        if useMarqueeMode, let marqueeTextField = marqueeTextField {
            marqueeTextField.setFontSize(fontSize)
        } else if let button = statusItem?.button {
            button.font = NSFont.systemFont(ofSize: fontSize)
        }
    }
    
    public func setMarqueeLoop(_ loop: Bool) {
        if useMarqueeMode, let marqueeTextField = marqueeTextField {
            marqueeTextField.setShouldLoop(loop)
        }
    }
    
    public func setToolTip(_ toolTip: String) {
        if let button = statusItem?.button {
            button.toolTip = toolTip
        }
    }
    
    public func setPopover(_ popover: NSPopover?) {
        self.popover = popover
        popover?.appearance = NSAppearance(named: .vibrantDark)
        popover?.behavior = .transient
        popover?.animates = true
        popover?.delegate = self
        
        if #available(macOS 14.0, *) {
            popover?.hasFullSizeContent = true
        }
    }
    
    public func popoverDidClose(_ notification: Notification) {
        isPopoverShown = false
        onPopoverClose?()
    }
    
    public func getIsPopoverShown() -> Bool {
        return isPopoverShown
    }
    
    public func setMenu(_ menu: NSMenu?) {
        trayMenu = menu
        trayMenu?.delegate = self
        statusItem?.menu = nil
    }
    
    public func menuDidClose(_ menu: NSMenu) {
        statusItem?.menu = nil
    }
    
    public func popUpMenu() {
        if let menu = trayMenu {
            statusItem?.menu = menu
            statusItem?.button?.performClick(nil)
        }
    }
    
    public func popUpPopover() {
        if let popover = popover {
            if popover.isShown {
                popover.close()
                isPopoverShown = false
                onPopoverClose?()
            } else {
                statusItem?.menu = nil
                popover.contentSize = NSSize(width: 360, height: 250)
                popover.show(relativeTo: bounds, of: self, preferredEdge: .minY)
                popover.contentViewController?.view.window?.makeKey()
                isPopoverShown = true
                onPopoverShow?()
            }
        }
    }
    
    public override func mouseDown(with event: NSEvent) {
        if event.buttonNumber == 0 {
            statusItem?.button?.highlight(true)
            onTrayIconMouseDown?()
        }
    }
    
    public override func mouseUp(with event: NSEvent) {
        if event.buttonNumber == 0 {
            statusItem?.button?.highlight(false)
            onTrayIconMouseUp?()
        }
    }
    
    public override func rightMouseDown(with event: NSEvent) {
        onTrayIconRightMouseDown?()
    }
    
    public override func rightMouseUp(with event: NSEvent) {
        onTrayIconRightMouseUp?()
    }
}
