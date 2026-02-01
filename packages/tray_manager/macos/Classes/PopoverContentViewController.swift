//
//  PopoverContentViewController.swift
//  tray_manager
//
//  Created by AI Assistant
//

import Cocoa
import CoreImage

public class PopoverContentViewController: NSViewController {
    private var artworkImageView: NSImageView!
    private var titleLabel: NSTextField!
    private var artistLabel: NSTextField!
    private var previousButton: NSButton!
    private var playPauseButton: NSButton!
    private var nextButton: NSButton!
    private var progressSlider: NSSlider!
    private var currentTimeLabel: NSTextField!
    private var totalTimeLabel: NSTextField!
    private var visualEffectView: NSVisualEffectView!
    private var backgroundImageView: NSImageView!
    private var backgroundGradientLayer: CAGradientLayer?
    private var controlStackView: NSStackView!
    private var separatorLine: NSBox!
    private var actionButtonsStackView: NSStackView!
    private var fullscreenButton: NSButton!
    private var settingsButton: NSButton!
    private var quitButton: NSButton!
    
    private var onPlayPause: (() -> Void)?
    private var onPrevious: (() -> Void)?
    private var onNext: (() -> Void)?
    private var onSeek: ((Double) -> Void)?
    private var onFullscreen: (() -> Void)?
    private var onSettings: (() -> Void)?
    private var onQuit: (() -> Void)?
    
    public override init(nibName nibNameOrNil: NSNib.Name?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public override func loadView() {
        let mainView = NSView()
        mainView.wantsLayer = true
        mainView.translatesAutoresizingMaskIntoConstraints = false
        
        backgroundImageView = NSImageView()
        backgroundImageView.imageScaling = .scaleAxesIndependently
        backgroundImageView.wantsLayer = true
        backgroundImageView.translatesAutoresizingMaskIntoConstraints = false
        backgroundImageView.setContentHuggingPriority(.defaultLow, for: .horizontal)
        backgroundImageView.setContentHuggingPriority(.defaultLow, for: .vertical)
        backgroundImageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        backgroundImageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        mainView.addSubview(backgroundImageView)
        
        visualEffectView = NSVisualEffectView()
        visualEffectView.material = .popover
        visualEffectView.blendingMode = .behindWindow
        visualEffectView.state = .active
        visualEffectView.alphaValue = 0.3
        visualEffectView.translatesAutoresizingMaskIntoConstraints = false
        mainView.addSubview(visualEffectView)
        
        let containerView = NSView()
        containerView.wantsLayer = true
        containerView.layer?.cornerRadius = 12
        containerView.layer?.masksToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        mainView.addSubview(containerView)
        
        view = mainView
        
        setupUI(in: containerView)
        setupConstraints(in: mainView, containerView: containerView)
        setDefaultArtwork()
    }
    
    private func setDefaultArtwork() {
        let defaultImage = createDefaultArtwork()
        setArtwork(defaultImage)
    }
    
    private func createDefaultArtwork() -> NSImage {
        let size = NSSize(width: 90, height: 90)
        let image = NSImage(size: size)
        image.lockFocus()
        
        let rect = NSRect(origin: .zero, size: size)
        let path = NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10)
        
        let gradient = NSGradient(colors: [
            NSColor.systemBlue.withAlphaComponent(0.6),
            NSColor.systemPurple.withAlphaComponent(0.4)
        ], atLocations: [0.0, 1.0], colorSpace: .deviceRGB)
        gradient?.draw(in: rect, angle: 135)
        
        path.fill()
        
        NSColor.white.withAlphaComponent(0.9).setFill()
        let musicNotePath = NSBezierPath()
        
        let centerX = size.width / 2
        let centerY = size.height / 2
        let noteSize: CGFloat = 24
        
        musicNotePath.move(to: NSPoint(x: centerX - noteSize * 0.4, y: centerY + noteSize * 0.3))
        musicNotePath.line(to: NSPoint(x: centerX - noteSize * 0.4, y: centerY - noteSize * 0.3))
        musicNotePath.line(to: NSPoint(x: centerX - noteSize * 0.2, y: centerY - noteSize * 0.3))
        musicNotePath.line(to: NSPoint(x: centerX - noteSize * 0.2, y: centerY + noteSize * 0.1))
        musicNotePath.line(to: NSPoint(x: centerX + noteSize * 0.2, y: centerY + noteSize * 0.1))
        musicNotePath.line(to: NSPoint(x: centerX + noteSize * 0.2, y: centerY - noteSize * 0.3))
        musicNotePath.line(to: NSPoint(x: centerX + noteSize * 0.4, y: centerY - noteSize * 0.3))
        musicNotePath.line(to: NSPoint(x: centerX + noteSize * 0.4, y: centerY + noteSize * 0.3))
        musicNotePath.close()
        musicNotePath.fill()
        
        image.unlockFocus()
        return image
    }
    
    private func setupUI(in containerView: NSView) {
        artworkImageView = NSImageView()
        artworkImageView.imageScaling = .scaleProportionallyUpOrDown
        artworkImageView.wantsLayer = true
        artworkImageView.layer?.cornerRadius = 10
        artworkImageView.layer?.masksToBounds = true
        artworkImageView.layer?.borderWidth = 1
        artworkImageView.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.3).cgColor
        artworkImageView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(artworkImageView)
        
        titleLabel = NSTextField(labelWithString: "Unknown Song")
        titleLabel.font = NSFont.systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = .labelColor
        titleLabel.alignment = .left
        titleLabel.isEditable = false
        titleLabel.isBordered = false
        titleLabel.backgroundColor = .clear
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.maximumNumberOfLines = 1
        containerView.addSubview(titleLabel)
        
        artistLabel = NSTextField(labelWithString: "Unknown Artist")
        artistLabel.font = NSFont.systemFont(ofSize: 13)
        artistLabel.textColor = .secondaryLabelColor
        artistLabel.alignment = .left
        artistLabel.isEditable = false
        artistLabel.isBordered = false
        artistLabel.backgroundColor = .clear
        artistLabel.translatesAutoresizingMaskIntoConstraints = false
        artistLabel.lineBreakMode = .byTruncatingTail
        artistLabel.maximumNumberOfLines = 1
        containerView.addSubview(artistLabel)
        
        controlStackView = NSStackView()
        controlStackView.orientation = .horizontal
        controlStackView.spacing = 8
        controlStackView.alignment = .centerY
        controlStackView.distribution = .equalSpacing
        controlStackView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(controlStackView)
        
        if #available(macOS 11.0, *) {
            previousButton = createControlButton(symbolName: "backward.end.fill", action: #selector(previousButtonClicked))
            playPauseButton = createControlButton(symbolName: "play.fill", action: #selector(playPauseButtonClicked))
            nextButton = createControlButton(symbolName: "forward.end.fill", action: #selector(nextButtonClicked))
        } else {
            previousButton = createTextButton(title: "◀", action: #selector(previousButtonClicked))
            playPauseButton = createTextButton(title: "▶", action: #selector(playPauseButtonClicked))
            nextButton = createTextButton(title: "▷", action: #selector(nextButtonClicked))
        }
        
        controlStackView.addArrangedSubview(previousButton)
        controlStackView.addArrangedSubview(playPauseButton)
        controlStackView.addArrangedSubview(nextButton)
        
        progressSlider = NSSlider()
        progressSlider.minValue = 0
        progressSlider.maxValue = 100
        progressSlider.doubleValue = 0
        progressSlider.target = self
        progressSlider.action = #selector(progressSliderChanged)
        progressSlider.controlSize = .regular
        progressSlider.isEnabled = false
        progressSlider.translatesAutoresizingMaskIntoConstraints = false
        progressSlider.layer?.backgroundColor = NSColor.gray.withAlphaComponent(0.2).cgColor
        progressSlider.layer?.cornerRadius = 8
        progressSlider.trackFillColor = NSColor.white.withAlphaComponent(0.8);
        containerView.addSubview(progressSlider)
        
        currentTimeLabel = NSTextField(labelWithString: "0:00")
        currentTimeLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        currentTimeLabel.textColor = .secondaryLabelColor
        currentTimeLabel.alignment = .right
        currentTimeLabel.isEditable = false
        currentTimeLabel.isBordered = false
        currentTimeLabel.backgroundColor = .clear
        currentTimeLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(currentTimeLabel)
        
        totalTimeLabel = NSTextField(labelWithString: "0:00")
        totalTimeLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        totalTimeLabel.textColor = .secondaryLabelColor
        totalTimeLabel.alignment = .left
        totalTimeLabel.isEditable = false
        totalTimeLabel.isBordered = false
        totalTimeLabel.backgroundColor = .clear
        totalTimeLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(totalTimeLabel)
        
        separatorLine = NSBox()
        separatorLine.boxType = .separator
        separatorLine.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(separatorLine)
        
        actionButtonsStackView = NSStackView()
        actionButtonsStackView.orientation = .horizontal
        actionButtonsStackView.spacing = 40
        actionButtonsStackView.alignment = .centerY
        actionButtonsStackView.distribution = .equalSpacing
        actionButtonsStackView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(actionButtonsStackView)
        
        fullscreenButton = NSButton()
        if #available(macOS 11.0, *) {
            if let image = NSImage(systemSymbolName: "arrow.up.left.and.arrow.down.right", accessibilityDescription: "Fullscreen") {
                image.isTemplate = true
                fullscreenButton.image = image
                fullscreenButton.imageScaling = .scaleNone
            }
        } else {
            fullscreenButton.title = "⛶"
        }
        fullscreenButton.bezelStyle = .shadowlessSquare
        fullscreenButton.isBordered = false
        fullscreenButton.wantsLayer = true
        fullscreenButton.layer?.cornerRadius = 8
        fullscreenButton.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.8).cgColor
        fullscreenButton.refusesFirstResponder = true
        fullscreenButton.target = self
        fullscreenButton.action = #selector(fullscreenButtonClicked)
        fullscreenButton.translatesAutoresizingMaskIntoConstraints = false
        fullscreenButton.widthAnchor.constraint(equalToConstant: 80).isActive = true
        fullscreenButton.heightAnchor.constraint(equalToConstant: 40).isActive = true
        actionButtonsStackView.addArrangedSubview(fullscreenButton)
        
        settingsButton = NSButton()
        if #available(macOS 11.0, *) {
            if let image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: "Settings") {
                image.isTemplate = true
                settingsButton.image = image
                settingsButton.imageScaling = .scaleNone
            }
        } else {
            settingsButton.title = "⚙"
        }
        settingsButton.bezelStyle = .shadowlessSquare
        settingsButton.isBordered = false
        settingsButton.wantsLayer = true
        settingsButton.layer?.cornerRadius = 8
        settingsButton.layer?.backgroundColor = NSColor.systemGray.withAlphaComponent(0.8).cgColor
        settingsButton.refusesFirstResponder = true
        settingsButton.target = self
        settingsButton.action = #selector(settingsButtonClicked)
        settingsButton.translatesAutoresizingMaskIntoConstraints = false
        settingsButton.widthAnchor.constraint(equalToConstant: 80).isActive = true
        settingsButton.heightAnchor.constraint(equalToConstant: 40).isActive = true
        actionButtonsStackView.addArrangedSubview(settingsButton)
        
        quitButton = NSButton()
        if #available(macOS 11.0, *) {
            if let image = NSImage(systemSymbolName: "power", accessibilityDescription: "Quit") {
                image.isTemplate = true
                quitButton.image = image
                quitButton.imageScaling = .scaleNone
            }
        } else {
            quitButton.title = "⏻"
        }
        quitButton.bezelStyle = .shadowlessSquare
        quitButton.isBordered = false
        quitButton.wantsLayer = true
        quitButton.layer?.cornerRadius = 8
        quitButton.layer?.backgroundColor = NSColor.systemRed.withAlphaComponent(0.8).cgColor
        quitButton.refusesFirstResponder = true
        quitButton.target = self
        quitButton.action = #selector(quitButtonClicked)
        quitButton.translatesAutoresizingMaskIntoConstraints = false
        quitButton.widthAnchor.constraint(equalToConstant: 80).isActive = true
        quitButton.heightAnchor.constraint(equalToConstant: 40).isActive = true
        actionButtonsStackView.addArrangedSubview(quitButton)
    }
    
    @available(macOS 11.0, *)
    private func createControlButton(symbolName: String, action: Selector) -> NSButton {
        let button = NSButton()
        if let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil) {
            image.isTemplate = true
            button.image = image
            button.imageScaling = .scaleProportionallyUpOrDown
        }
        button.bezelStyle = .shadowlessSquare
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 6
        button.layer?.backgroundColor = .clear
        button.refusesFirstResponder = true
        button.target = self
        button.action = action
        button.widthAnchor.constraint(equalToConstant: 32).isActive = true
        button.heightAnchor.constraint(equalToConstant: 32).isActive = true
        return button
    }
    
    private func createTextButton(title: String, action: Selector) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 6
        button.layer?.backgroundColor = .clear
        button.widthAnchor.constraint(equalToConstant: 32).isActive = true
        button.heightAnchor.constraint(equalToConstant: 32).isActive = true
        return button
    }
    
    private func setupConstraints(in mainView: NSView, containerView: NSView) {
        NSLayoutConstraint.activate([
            backgroundImageView.leadingAnchor.constraint(equalTo: mainView.leadingAnchor),
            backgroundImageView.trailingAnchor.constraint(equalTo: mainView.trailingAnchor),
            backgroundImageView.topAnchor.constraint(equalTo: mainView.topAnchor),
            backgroundImageView.bottomAnchor.constraint(equalTo: mainView.bottomAnchor),
            
            visualEffectView.leadingAnchor.constraint(equalTo: mainView.leadingAnchor),
            visualEffectView.trailingAnchor.constraint(equalTo: mainView.trailingAnchor),
            visualEffectView.topAnchor.constraint(equalTo: mainView.topAnchor),
            visualEffectView.bottomAnchor.constraint(equalTo: mainView.bottomAnchor),
            
            containerView.widthAnchor.constraint(equalToConstant: 360),
            containerView.heightAnchor.constraint(equalToConstant: 250),
            
            artworkImageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 14),
            artworkImageView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 30),
            artworkImageView.widthAnchor.constraint(equalToConstant: 90),
            artworkImageView.heightAnchor.constraint(equalToConstant: 90),
            
            titleLabel.leadingAnchor.constraint(equalTo: artworkImageView.trailingAnchor, constant: 14),
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 14),
            titleLabel.widthAnchor.constraint(equalToConstant: 230),
            
            artistLabel.leadingAnchor.constraint(equalTo: artworkImageView.trailingAnchor, constant: 14),
            artistLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            artistLabel.widthAnchor.constraint(equalToConstant: 230),
            
            controlStackView.leadingAnchor.constraint(equalTo: artworkImageView.trailingAnchor, constant: 14),
            controlStackView.topAnchor.constraint(equalTo: artistLabel.bottomAnchor, constant: 10),
            controlStackView.widthAnchor.constraint(equalToConstant: 230),
            controlStackView.heightAnchor.constraint(equalToConstant: 32),
            
            progressSlider.leadingAnchor.constraint(equalTo: artworkImageView.trailingAnchor, constant: 14),
            progressSlider.topAnchor.constraint(equalTo: controlStackView.bottomAnchor, constant: 12),
            progressSlider.widthAnchor.constraint(equalToConstant: 230),
            progressSlider.heightAnchor.constraint(equalToConstant: 24),
            
            currentTimeLabel.leadingAnchor.constraint(equalTo: artworkImageView.trailingAnchor, constant: 14),
            currentTimeLabel.topAnchor.constraint(equalTo: progressSlider.bottomAnchor, constant: 6),
            currentTimeLabel.widthAnchor.constraint(equalToConstant: 40),
            
            totalTimeLabel.trailingAnchor.constraint(equalTo: progressSlider.trailingAnchor),
            totalTimeLabel.topAnchor.constraint(equalTo: progressSlider.bottomAnchor, constant: 6),
            totalTimeLabel.widthAnchor.constraint(equalToConstant: 40),
            
            separatorLine.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 14),
            separatorLine.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -14),
            separatorLine.topAnchor.constraint(equalTo: totalTimeLabel.bottomAnchor, constant: 14),
            separatorLine.heightAnchor.constraint(equalToConstant: 1),
            
            actionButtonsStackView.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            actionButtonsStackView.topAnchor.constraint(equalTo: separatorLine.bottomAnchor, constant: 12),
            
            containerView.bottomAnchor.constraint(equalTo: actionButtonsStackView.bottomAnchor, constant: 14)
        ])
        
        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: mainView.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: mainView.centerYAnchor)
        ])
    }
    
    @objc private func previousButtonClicked() {
        onPrevious?()
    }
    
    @objc private func playPauseButtonClicked() {
        onPlayPause?()
    }
    
    @objc private func nextButtonClicked() {
        onNext?()
    }
    
    @objc private func fullscreenButtonClicked() {
        onFullscreen?()
    }
    
    @objc private func settingsButtonClicked() {
        onSettings?()
    }
    
    @objc private func quitButtonClicked() {
        onQuit?()
    }
    
    @objc private func progressSliderChanged() {
        onSeek?(progressSlider.doubleValue)
    }
    
    public func setArtwork(_ image: NSImage?) {
        artworkImageView?.image = image
        if let image = image {
            let blurredImage = applyBlur(to: image, radius: 20)
            backgroundImageView?.image = blurredImage
            
            if let dominantColor = extractDominantColor(from: image) {
                applyBackgroundColor(dominantColor)
            }
        }
    }
    
    private func extractDominantColor(from image: NSImage) -> NSColor? {
        guard let imageData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: imageData),
              let ciImage = CIImage(bitmapImageRep: bitmap) else {
            return nil
        }
        
        let extent = ciImage.extent
        let context = CIContext(options: nil)
        
        guard let cgImage = context.createCGImage(ciImage, from: extent) else {
            return nil
        }
        
        let width = Int(extent.width)
        let height = Int(extent.height)
        
        guard let pixelData = cgImage.dataProvider?.data else {
            return nil
        }
        
        let data = CFDataGetBytePtr(pixelData as CFData)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var count: CGFloat = 0
        
        let bytesPerPixel = cgImage.bitsPerPixel / 8
        let bytesPerRow = cgImage.bytesPerRow
        
        let sampleStep = max(1, min(width, height) / 100)
        
        for y in stride(from: 0, to: height, by: sampleStep) {
            for x in stride(from: 0, to: width, by: sampleStep) {
                let offset = y * bytesPerRow + x * bytesPerPixel
                red += CGFloat(data![offset])
                green += CGFloat(data![offset + 1])
                blue += CGFloat(data![offset + 2])
                count += 1
            }
        }
        
        guard count > 0 else {
            return nil
        }
        
        red /= count
        green /= count
        blue /= count
        
        return NSColor(red: red / 255.0, green: green / 255.0, blue: blue / 255.0, alpha: 1.0)
    }
    
    private func applyBackgroundColor(_ color: NSColor) {
        view.layer?.backgroundColor = color.cgColor
    }
    
    private func applyBlur(to image: NSImage, radius: Double) -> NSImage {
        guard let imageData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: imageData),
              let ciImage = CIImage(bitmapImageRep: bitmap) else {
            return image
        }
        
        let blurFilter = CIFilter(name: "CIGaussianBlur")
        blurFilter?.setValue(ciImage, forKey: kCIInputImageKey)
        blurFilter?.setValue(radius, forKey: kCIInputRadiusKey)
        
        guard let outputImage = blurFilter?.outputImage else {
            return image
        }
        
        let context = CIContext(options: nil)
        let outputBounds = ciImage.extent
        
        guard let outputBitmap = context.createCGImage(outputImage, from: outputBounds) else {
            return image
        }
        
        let blurredImage = NSImage(cgImage: outputBitmap, size: image.size)
        return blurredImage
    }
    
    public func setTitle(_ title: String) {
        titleLabel?.stringValue = title
    }
    
    public func setArtist(_ artist: String) {
        artistLabel?.stringValue = artist
    }
    
    public func setPlayState(_ isPlaying: Bool) {
        if #available(macOS 11.0, *) {
            let imageName = isPlaying ? "pause.fill" : "play.fill"
            if let image = NSImage(systemSymbolName: imageName, accessibilityDescription: nil) {
                playPauseButton?.image = image
            }
        } else {
            let title = isPlaying ? "⏸" : "▶"
            playPauseButton?.title = title
        }
    }
    
    public func setProgress(_ progress: Double) {
        progressSlider?.doubleValue = progress
    }
    
    public func setCurrentTime(_ time: Double) {
        currentTimeLabel?.stringValue = formatTime(time)
    }
    
    public func setTotalTime(_ time: Double) {
        totalTimeLabel?.stringValue = formatTime(time)
        progressSlider?.maxValue = time
    }
    
    private func formatTime(_ time: Double) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    public func setOnPlayPause(_ callback: @escaping () -> Void) {
        onPlayPause = callback
    }
    
    public func setOnPrevious(_ callback: @escaping () -> Void) {
        onPrevious = callback
    }
    
    public func setOnNext(_ callback: @escaping () -> Void) {
        onNext = callback
    }
    
    public func setOnSeek(_ callback: @escaping (Double) -> Void) {
        onSeek = callback
    }
    
    public func setOnFullscreen(_ callback: @escaping () -> Void) {
        onFullscreen = callback
    }
    
    public func setOnSettings(_ callback: @escaping () -> Void) {
        onSettings = callback
    }
    
    public func setOnQuit(_ callback: @escaping () -> Void) {
        onQuit = callback
    }
}