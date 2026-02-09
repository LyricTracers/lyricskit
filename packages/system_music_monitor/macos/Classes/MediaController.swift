import Foundation

public final class MediaController {
    private var listeningProcess: Process?
    private var dataBuffer = Data()
    private var isPlaying = false
    private var seekTimer: Timer?

    public var onTrackInfoReceived: ((TrackInfo?, [String: Any]?) -> Void)?
    public var onPlaybackStateReceived: ((Int?) -> Void)?
    public var onDecodingError: ((Error, Data) -> Void)?
    public var onListenerTerminated: (() -> Void)?

    public var bundleIdentifiers: [String] {
        didSet {
            if listeningProcess != nil {
                stopListening()
                startListening()
            }
        }
    }

    public init(bundleIdentifiers: [String] = []) {
        self.bundleIdentifiers = bundleIdentifiers
    }

    private var perlScriptPath: String? {
        let bundle = Bundle(for: MediaController.self)
        guard let path = bundle.path(forResource: "run", ofType: "pl") else {
            assertionFailure("run.pl script not found in bundle resources.")
            return nil
        }
        return path
    }

    private var libraryPath: String? {
        let bundle = Bundle(for: MediaController.self)
        guard let path = bundle.executablePath else {
            assertionFailure("Could not locate the executable path for the system_music_monitor framework.")
            return nil
        }
        return path
    }

    private func configureProcessEnvironment(_ process: Process) {
        let bundle = Bundle(for: MediaController.self)
        if let frameworksPath = bundle.privateFrameworksPath {
            process.environment = ProcessInfo.processInfo.environment
            process.environment?["DYLD_LIBRARY_PATH"] = frameworksPath
        }
    }

    @discardableResult
    private func runPerlCommand(arguments: [String]) -> (output: String?, error: String?, terminationStatus: Int32) {
        guard let scriptPath = perlScriptPath else {
            return (nil, "Perl script not found.", -1)
        }
        guard let libraryPath = libraryPath else {
            return (nil, "Dynamic library path not found.", -1)
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        process.arguments = [scriptPath, libraryPath] + arguments
        
        configureProcessEnvironment(process)

        let outputPipe = Pipe()
        process.standardOutput = outputPipe

        let errorPipe = Pipe()
        process.standardError = errorPipe

        var outputData = Data()
        var errorData = Data()
        let outputLock = NSLock()
        let errorLock = NSLock()

        outputPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty {
                outputLock.lock()
                outputData.append(data)
                outputLock.unlock()
            }
        }

        errorPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty {
                errorLock.lock()
                errorData.append(data)
                errorLock.unlock()
            }
        }

        do {
            try process.run()
            process.waitUntilExit()

            outputPipe.fileHandleForReading.readabilityHandler = nil
            errorPipe.fileHandleForReading.readabilityHandler = nil

            outputLock.lock()
            let remainingOutput = outputPipe.fileHandleForReading.readDataToEndOfFile()
            outputData.append(remainingOutput)
            outputLock.unlock()

            errorLock.lock()
            let remainingError = errorPipe.fileHandleForReading.readDataToEndOfFile()
            errorData.append(remainingError)
            errorLock.unlock()

            let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let errorOutput = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)

            return (output, errorOutput, process.terminationStatus)
        } catch {
            outputPipe.fileHandleForReading.readabilityHandler = nil
            errorPipe.fileHandleForReading.readabilityHandler = nil
            return (nil, error.localizedDescription, -1)
        }
    }

    public func startListening() {
        guard listeningProcess == nil else {
            print("Listener process is already running.")
            return
        }

        guard let scriptPath = perlScriptPath else {
            return
        }
        guard let libraryPath = libraryPath else {
            return
        }

        listeningProcess = Process()
        listeningProcess?.executableURL = URL(fileURLWithPath: "/usr/bin/perl")

        var arguments = [scriptPath]
        if !bundleIdentifiers.isEmpty {
            arguments.append("--id")
            arguments.append(bundleIdentifiers.joined(separator: "|"))
        }
        arguments.append(contentsOf: [libraryPath, "loop"])
        listeningProcess?.arguments = arguments
        
        configureProcessEnvironment(listeningProcess!)

        let outputPipe = Pipe()
        listeningProcess?.standardOutput = outputPipe

        outputPipe.fileHandleForReading.readabilityHandler = { [weak self] fileHandle in
            guard let self = self else { return }

            let incomingData = fileHandle.availableData
            if incomingData.isEmpty {
                return
            }

            self.dataBuffer.append(incomingData)

            while let range = self.dataBuffer.firstRange(of: "\n".data(using: .utf8)!) {
                let lineData = self.dataBuffer.subdata(in: 0 ..< range.lowerBound)

                self.dataBuffer.removeSubrange(0 ..< range.upperBound)

                if !lineData.isEmpty {
                    self.processIncomingLine(lineData, userInfo: nil)
                }
            }
        }

        listeningProcess?.terminationHandler = { [weak self] process in
            DispatchQueue.main.async { [weak self] in
                self?.listeningProcess = nil
                self?.onListenerTerminated?()
            }
        }

        do {
            try listeningProcess?.run()
        } catch {
            print("Failed to start listening process: \(error)")
            listeningProcess = nil
        }
    }

    private func processIncomingLine(_ lineData: Data, userInfo: [String: Any]? = nil) {
        guard !lineData.isEmpty else { return }
        do {
            let rawInfo = try JSONSerialization.jsonObject(with: lineData) as? [AnyHashable: Any] ?? [:]
            let notificationName = rawInfo["notificationName"] as? String ?? ""
            let payload = rawInfo["payload"] as? [AnyHashable: Any] ?? [:]

            if notificationName == "kMRMediaRemoteNowPlayingInfoDidChangeNotification" {
                let trackInfo: TrackInfo?
                if payload.isEmpty {
                    trackInfo = nil
                } else {
                    trackInfo = try JSONDecoder().decode(TrackInfo.self, from: JSONSerialization.data(withJSONObject: payload))
                }
                let capturedTrackInfo = trackInfo
                let capturedUserInfo = userInfo
                DispatchQueue.main.async { [weak self] in
                    self?.onTrackInfoReceived?(capturedTrackInfo, capturedUserInfo)
                }
            } else if notificationName == "kMRMediaRemoteNowPlayingApplicationPlaybackStateDidChangeNotification" {
                let playbackState = payload["playbackState"] as? Int
                let capturedPlaybackState = playbackState
                DispatchQueue.main.async { [weak self] in
                    self?.onPlaybackStateReceived?(capturedPlaybackState)
                }
            }
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.onDecodingError?(error, lineData)
            }
        }
    }

    public func stopListening() {
        listeningProcess?.terminate()
        listeningProcess = nil
    }

    public func play() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = self?.runPerlCommand(arguments: ["play"])
            if let error = result?.error, !error.isEmpty {
                print("MediaController play error: \(error)")
            }
            if let status = result?.terminationStatus, status != 0 {
                print("MediaController play terminated with status: \(status)")
            }
        }
    }

    public func pause() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = self?.runPerlCommand(arguments: ["pause"])
            if let error = result?.error, !error.isEmpty {
                print("MediaController pause error: \(error)")
            }
            if let status = result?.terminationStatus, status != 0 {
                print("MediaController pause terminated with status: \(status)")
            }
        }
    }

    public func togglePlayPause() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = self?.runPerlCommand(arguments: ["toggle_play_pause"])
            if let error = result?.error, !error.isEmpty {
                print("MediaController togglePlayPause error: \(error)")
            }
            if let status = result?.terminationStatus, status != 0 {
                print("MediaController togglePlayPause terminated with status: \(status)")
            }
        }
    }

    public func nextTrack() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = self?.runPerlCommand(arguments: ["next_track"])
            if let error = result?.error, !error.isEmpty {
                print("MediaController nextTrack error: \(error)")
            }
            if let status = result?.terminationStatus, status != 0 {
                print("MediaController nextTrack terminated with status: \(status)")
            }
        }
    }

    public func previousTrack() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = self?.runPerlCommand(arguments: ["previous_track"])
            if let error = result?.error, !error.isEmpty {
                print("MediaController previousTrack error: \(error)")
            }
            if let status = result?.terminationStatus, status != 0 {
                print("MediaController previousTrack terminated with status: \(status)")
            }
        }
    }

    public func stop() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = self?.runPerlCommand(arguments: ["stop"])
            if let error = result?.error, !error.isEmpty {
                print("MediaController stop error: \(error)")
            }
            if let status = result?.terminationStatus, status != 0 {
                print("MediaController stop terminated with status: \(status)")
            }
        }
    }

    public func updatePlayerState(userInfo: [String: Any] = [:]) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = self?.runPerlCommand(arguments: ["update_player_state"])
            if let output = result?.output, !output.isEmpty {
                let lines = output.components(separatedBy: .newlines)
                let capturedUserInfo = userInfo
                for line in lines {
                    if let data = line.data(using: .utf8) {
                        self?.processIncomingLine(data, userInfo: capturedUserInfo)
                    }
                }
            }
        }
    }

    public func setTime(seconds: Double) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.runPerlCommand(arguments: ["set_time", String(seconds)])
        }
    }
}
