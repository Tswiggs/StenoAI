import AVFoundation
import ScreenCaptureKit
import Foundation

class RecordingManager: NSObject {
    private var audioEngine: AVAudioEngine?
    private var audioFile: AVAudioFile?
    private var currentRecordingPath: String?
    private var recordingsDir: URL

    override init() {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        recordingsDir = homeDir
            .appendingPathComponent("MeetingRecorder")
            .appendingPathComponent("Recordings")

        super.init()

        // Create recordings directory
        try? FileManager.default.createDirectory(
            at: recordingsDir,
            withIntermediateDirectories: true
        )
    }

    func startRecording() {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = dateFormatter.string(from: Date())

        let fileName = "meeting_\(timestamp).wav"
        let filePath = recordingsDir.appendingPathComponent(fileName)
        currentRecordingPath = filePath.path

        // Use ScreenCaptureKit for system audio capture
        Task {
            await startScreenCapture(outputPath: filePath)
        }
    }

    private func startScreenCapture(outputPath: URL) async {
        do {
            // Get available content
            let availableContent = try await SCShareableContent.excludingDesktopWindows(
                false,
                onScreenWindowsOnly: true
            )

            // Create filter for system audio
            let filter = SCContentFilter(
                display: availableContent.displays.first!,
                excludingWindows: []
            )

            // Configure stream
            let config = SCStreamConfiguration()
            config.capturesAudio = true
            config.sampleRate = 48000
            config.channelCount = 2

            // Create stream
            let stream = SCStream(
                filter: filter,
                configuration: config,
                delegate: nil
            )

            // Start capture with audio handler
            let audioCapture = AudioCaptureHandler(outputPath: outputPath)
            try stream.addStreamOutput(
                audioCapture,
                type: .audio,
                sampleHandlerQueue: DispatchQueue(label: "audio.capture.queue")
            )

            try await stream.startCapture()

            print("Screen capture started, recording to: \(outputPath.path)")

            // Store stream reference
            self.audioEngine = AVAudioEngine() // Reusing this to store stream reference
            objc_setAssociatedObject(
                self.audioEngine!,
                "stream",
                stream,
                .OBJC_ASSOCIATION_RETAIN
            )

        } catch {
            print("Failed to start screen capture: \(error)")
            // Fallback to microphone recording
            await startMicrophoneRecording(outputPath: outputPath)
        }
    }

    private func startMicrophoneRecording(outputPath: URL) async {
        do {
            // Check microphone permission first
            let micPermission = AVCaptureDevice.authorizationStatus(for: .audio)
            if micPermission != .authorized {
                print("Microphone permission not granted. Requesting...")
                let granted = await AVCaptureDevice.requestAccess(for: .audio)
                if !granted {
                    print("Microphone permission denied. Cannot record.")
                    return
                }
            }

            let engine = AVAudioEngine()
            let inputNode = engine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)

            // Verify we have a valid format
            guard recordingFormat.sampleRate > 0 && recordingFormat.channelCount > 0 else {
                print("Invalid audio format from input node")
                return
            }

            // Create audio file
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatLinearPCM),
                AVSampleRateKey: recordingFormat.sampleRate,
                AVNumberOfChannelsKey: Int(recordingFormat.channelCount),
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false
            ]

            let file = try AVAudioFile(
                forWriting: outputPath,
                settings: settings
            )

            inputNode.installTap(onBus: 0, bufferSize: 4096, format: recordingFormat) { buffer, _ in
                try? file.write(from: buffer)
            }

            try engine.start()

            // Only assign if everything succeeded
            self.audioEngine = engine
            self.audioFile = file

            print("Microphone recording started (fallback mode)")

        } catch {
            print("Failed to start microphone recording: \(error)")
            // Clean up on failure
            self.audioEngine = nil
            self.audioFile = nil
        }
    }

    func stopRecording() async -> String? {
        if let engine = audioEngine,
           let stream = objc_getAssociatedObject(engine, "stream") as? SCStream {
            do {
                try await stream.stopCapture()
                print("Screen capture stopped")
            } catch {
                print("Error stopping capture: \(error)")
            }
        }

        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine = nil
        audioFile = nil

        return currentRecordingPath
    }
}

// MARK: - Audio Capture Handler
class AudioCaptureHandler: NSObject, SCStreamOutput {
    private let outputPath: URL
    private var audioFile: AVAudioFile?
    private var isFirstBuffer = true

    init(outputPath: URL) {
        self.outputPath = outputPath
        super.init()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio else { return }

        // Initialize audio file on first buffer
        if isFirstBuffer {
            isFirstBuffer = false
            setupAudioFile(from: sampleBuffer)
        }

        // Write audio buffer to file
        if let audioFile = audioFile,
           let formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer) {
            var audioBufferList = AudioBufferList()
            var blockBuffer: CMBlockBuffer?

            CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
                sampleBuffer,
                bufferListSizeNeededOut: nil,
                bufferListOut: &audioBufferList,
                bufferListSize: MemoryLayout<AudioBufferList>.size,
                blockBufferAllocator: nil,
                blockBufferMemoryAllocator: nil,
                flags: 0,
                blockBufferOut: &blockBuffer
            )

            // Convert to AVAudioPCMBuffer and write
            let format = AVAudioFormat(cmAudioFormatDescription: formatDescription)
            let frameCount = CMSampleBufferGetNumSamples(sampleBuffer)
            if let pcmBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frameCount)) {
                pcmBuffer.frameLength = pcmBuffer.frameCapacity
                try? audioFile.write(from: pcmBuffer)
            }
        }
    }

    private func setupAudioFile(from sampleBuffer: CMSampleBuffer) {
        guard let formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer) else {
            return
        }

        let format = AVAudioFormat(cmAudioFormatDescription: formatDescription)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: format.sampleRate,
            AVNumberOfChannelsKey: format.channelCount,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ]

        do {
            audioFile = try AVAudioFile(forWriting: outputPath, settings: settings)
            print("Audio file initialized at: \(outputPath.path)")
        } catch {
            print("Failed to create audio file: \(error)")
        }
    }
}
