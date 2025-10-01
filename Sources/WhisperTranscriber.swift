import Foundation

class WhisperTranscriber {
    private let whisperExecutablePath: String
    private let modelPath: String

    init(whisperExecutablePath: String? = nil, modelPath: String? = nil) {
        // Use provided paths or default to the whisper.cpp installation in the project directory
        let projectRoot = "/Users/tylerswensen/MeetingRecorder"
        self.whisperExecutablePath = whisperExecutablePath ?? "\(projectRoot)/whisper.cpp/build/bin/whisper-cli"
        self.modelPath = modelPath ?? "\(projectRoot)/whisper.cpp/models/ggml-base.en.bin"
    }

    /// Transcribes an audio file using whisper.cpp with timing information
    /// - Parameter audioFilePath: Absolute path to the audio file to transcribe
    /// - Returns: Array of transcript segments with timestamps, or nil if transcription fails
    func transcribeWithTimestamps(audioFilePath: String) async -> [TranscriptSegment]? {
        // Validate that the audio file exists
        guard FileManager.default.fileExists(atPath: audioFilePath) else {
            print("Error: Audio file does not exist at path: \(audioFilePath)")
            return nil
        }

        // Validate that the whisper executable exists
        guard FileManager.default.fileExists(atPath: whisperExecutablePath) else {
            print("Error: Whisper executable not found at: \(whisperExecutablePath)")
            return nil
        }

        // Validate that the model exists
        guard FileManager.default.fileExists(atPath: modelPath) else {
            print("Error: Whisper model not found at: \(modelPath)")
            return nil
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: whisperExecutablePath)

        // Arguments for whisper-cli WITH timestamps:
        // -m: model path
        // -f: input file path
        // -t: number of threads
        // -osrt: output in SRT format (includes timestamps)
        let outputFile = audioFilePath.replacingOccurrences(of: ".wav", with: ".srt")
        process.arguments = [
            "-m", modelPath,
            "-f", audioFilePath,
            "-t", "4",
            "-osrt"  // Output SRT format with timestamps
        ]

        let outputPipe = Pipe()
        let errorPipe = Pipe()

        process.standardOutput = outputPipe
        process.standardError = errorPipe

        do {
            try process.run()
            process.waitUntilExit()

            if process.terminationStatus != 0 {
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                if let errorString = String(data: errorData, encoding: .utf8) {
                    print("Whisper transcription error: \(errorString)")
                }
                return nil
            }

            // Read the SRT file
            guard let srtContent = try? String(contentsOfFile: outputFile, encoding: .utf8) else {
                print("Error: Could not read SRT output file")
                return nil
            }

            // Parse SRT into segments
            let segments = parseSRT(srtContent)

            // Clean up SRT file
            try? FileManager.default.removeItem(atPath: outputFile)

            return segments.isEmpty ? nil : segments

        } catch {
            print("Error running whisper transcription: \(error.localizedDescription)")
            return nil
        }
    }

    /// Transcribes an audio file using whisper.cpp
    /// - Parameter audioFilePath: Absolute path to the audio file to transcribe
    /// - Returns: The transcribed text, or nil if transcription fails
    func transcribe(audioFilePath: String) async -> String? {
        // Validate that the audio file exists
        guard FileManager.default.fileExists(atPath: audioFilePath) else {
            print("Error: Audio file does not exist at path: \(audioFilePath)")
            return nil
        }

        // Validate that the whisper executable exists
        guard FileManager.default.fileExists(atPath: whisperExecutablePath) else {
            print("Error: Whisper executable not found at: \(whisperExecutablePath)")
            return nil
        }

        // Validate that the model exists
        guard FileManager.default.fileExists(atPath: modelPath) else {
            print("Error: Whisper model not found at: \(modelPath)")
            return nil
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: whisperExecutablePath)

        // Arguments for whisper-cli:
        // -m: model path
        // -f: input file path
        // -nt: no timestamps in output
        // -t: number of threads (default to 4 for good performance)
        process.arguments = [
            "-m", modelPath,
            "-f", audioFilePath,
            "-nt",  // No timestamps - cleaner text output
            "-t", "4"  // Use 4 threads for better performance
        ]

        let outputPipe = Pipe()
        let errorPipe = Pipe()

        process.standardOutput = outputPipe
        process.standardError = errorPipe

        do {
            try process.run()
            process.waitUntilExit()

            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

            if process.terminationStatus != 0 {
                if let errorString = String(data: errorData, encoding: .utf8) {
                    print("Whisper transcription error: \(errorString)")
                }
                return nil
            }

            guard let output = String(data: outputData, encoding: .utf8) else {
                print("Error: Could not decode transcription output")
                return nil
            }

            // Extract the transcribed text from the output
            // whisper-cli outputs various debug info, but the transcribed text
            // is typically in the output after processing
            let transcribedText = extractTranscriptionText(from: output)

            return transcribedText.isEmpty ? nil : transcribedText

        } catch {
            print("Error running whisper transcription: \(error.localizedDescription)")
            return nil
        }
    }

    /// Extracts the actual transcription text from whisper-cli output
    /// - Parameter output: The full output from whisper-cli
    /// - Returns: The cleaned transcription text
    private func extractTranscriptionText(from output: String) -> String {
        // Split output into lines
        let lines = output.components(separatedBy: .newlines)

        var transcriptionLines: [String] = []

        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)

            // Skip empty lines and debug/info lines
            if trimmedLine.isEmpty {
                continue
            }

            // Skip lines that look like debug output
            if trimmedLine.hasPrefix("[") ||
               trimmedLine.contains("whisper_") ||
               trimmedLine.contains("processing") ||
               trimmedLine.contains("load time") ||
               trimmedLine.contains("fallbacks") ||
               trimmedLine.contains("system_info") {
                continue
            }

            // Collect actual transcription text
            // The -nt flag removes timestamps, so the output should be clean text
            transcriptionLines.append(trimmedLine)
        }

        // Join all transcription lines with spaces
        return transcriptionLines.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Parses SRT format content into transcript segments
    /// - Parameter srtContent: The SRT formatted text
    /// - Returns: Array of transcript segments
    private func parseSRT(_ srtContent: String) -> [TranscriptSegment] {
        var segments: [TranscriptSegment] = []
        let blocks = srtContent.components(separatedBy: "\n\n")

        for block in blocks {
            let lines = block.components(separatedBy: "\n")
            guard lines.count >= 3 else { continue }

            // Line 0: sequence number
            // Line 1: timestamp (00:00:00,000 --> 00:00:05,000)
            // Line 2+: text

            let timestampLine = lines[1]
            let textLines = Array(lines[2...])

            // Parse timestamps
            let timestamps = timestampLine.components(separatedBy: " --> ")
            guard timestamps.count == 2 else { continue }

            let startTime = parseTimestamp(timestamps[0])
            let endTime = parseTimestamp(timestamps[1])
            let text = textLines.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)

            if !text.isEmpty {
                segments.append(TranscriptSegment(
                    startTime: startTime,
                    endTime: endTime,
                    text: text
                ))
            }
        }

        return segments
    }

    /// Parses SRT timestamp format (00:00:05,000) to TimeInterval
    /// - Parameter timestamp: The timestamp string
    /// - Returns: TimeInterval in seconds
    private func parseTimestamp(_ timestamp: String) -> TimeInterval {
        // Format: 00:00:05,000 (hours:minutes:seconds,milliseconds)
        let cleaned = timestamp.trimmingCharacters(in: .whitespaces)
        let parts = cleaned.replacingOccurrences(of: ",", with: ".").components(separatedBy: ":")

        guard parts.count == 3 else { return 0 }

        let hours = Double(parts[0]) ?? 0
        let minutes = Double(parts[1]) ?? 0
        let seconds = Double(parts[2]) ?? 0

        return hours * 3600 + minutes * 60 + seconds
    }

    /// Transcribes an audio file and saves the result to a text file
    /// - Parameters:
    ///   - audioFilePath: Absolute path to the audio file to transcribe
    ///   - outputFilePath: Absolute path where the transcription should be saved
    /// - Returns: True if successful, false otherwise
    func transcribeToFile(audioFilePath: String, outputFilePath: String) async -> Bool {
        guard let transcription = await transcribe(audioFilePath: audioFilePath) else {
            return false
        }

        do {
            try transcription.write(toFile: outputFilePath, atomically: true, encoding: .utf8)
            return true
        } catch {
            print("Error writing transcription to file: \(error.localizedDescription)")
            return false
        }
    }
}
