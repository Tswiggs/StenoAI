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
