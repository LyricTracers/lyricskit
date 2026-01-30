//
//  TrayIcon.swift
//  tray_manager
//
//  Created by Lijy91 on 2022/5/15.
//

public class TrayIcon: NSView {
    public var onTrayIconMouseDown:(() -> Void)?
    public var onTrayIconMouseUp:(() -> Void)?
    public var onTrayIconRightMouseDown:(() -> Void)?
    public var onTrayIconRightMouseUp:(() -> Void)?
    
    var statusItem: NSStatusItem?
    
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
            if self.superview == nil {
                button.addSubview(self)
            }
            button.image = image
            button.imagePosition = imagePosition == "right" ? NSControl.ImagePosition.imageRight : NSControl.ImagePosition.imageLeft
            self.frame = button.frame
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
            button.title = title
            if self.superview != nil {
                self.frame = button.frame
            }
        }
    }
    
    public func setFontSize(_ fontSize: CGFloat) {
        if let button = statusItem?.button {
            button.font = NSFont.systemFont(ofSize: fontSize)
            if self.superview != nil {
                self.frame = button.frame
            }
        }
    }
    
    public func setToolTip(_ toolTip: String) {
        if let button = statusItem?.button {
            button.toolTip = toolTip
        }
    }
    
    public override func mouseDown(with event: NSEvent) {
        statusItem?.button?.highlight(true)
        onTrayIconMouseDown?()
    }
    
    public override func mouseUp(with event: NSEvent) {
        statusItem?.button?.highlight(false)
        onTrayIconMouseUp?()
    }
    
    public override func rightMouseDown(with event: NSEvent) {
        onTrayIconRightMouseDown?()
    }
    
    public override func rightMouseUp(with event: NSEvent) {
        onTrayIconRightMouseUp?()
    }
}
