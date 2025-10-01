import Foundation
import FluidAudio
import AVFoundation

/// Service for performing speaker diarization on audio files
class SpeakerDiarization {

    /// Performs speaker diarization on an audio file
    /// - Parameter audioFilePath: Path to the audio file
    /// - Returns: Array of speaker segments with timing information
    func diarize(audioFilePath: String) async -> [SpeakerSegment]? {
        guard FileManager.default.fileExists(atPath: audioFilePath) else {
            print("Error: Audio file does not exist at path: \(audioFilePath)")
            return nil
        }

        do {
            // Download and initialize diarization models
            print("Initializing diarization models...")
            _ = try await DiarizerModels.downloadIfNeeded()

            // Initialize diarizer with default 0.7 threshold
            let diarizer = DiarizerManager()

            // Load audio samples (FluidAudio requires 16kHz mono)
            print("Loading audio samples...")
            let samples = try await loadSamples16kMono(path: audioFilePath)

            // Perform diarization
            print("Running speaker diarization...")
            let result = try diarizer.performCompleteDiarization(samples)

            print("Diarization complete: found \(Set(result.segments.map { $0.speakerId }).count) speakers")

            // Convert FluidAudio results to our SpeakerSegment format
            return result.segments.map { segment in
                SpeakerSegment(
                    startTime: TimeInterval(segment.startTimeSeconds),
                    endTime: TimeInterval(segment.endTimeSeconds),
                    speakerID: Int(segment.speakerId) ?? 0
                )
            }

        } catch {
            print("Error performing speaker diarization: \(error)")
            return nil
        }
    }

    /// Loads audio file and converts to 16kHz mono samples for FluidAudio
    /// - Parameter path: Path to audio file
    /// - Returns: Array of Float samples
    private func loadSamples16kMono(path: String) async throws -> [Float] {
        let audioURL = URL(fileURLWithPath: path)
        let audioFile = try AVAudioFile(forReading: audioURL)

        // Read entire file into buffer
        let format = audioFile.processingFormat
        let frameCount = AVAudioFrameCount(audioFile.length)

        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            throw NSError(domain: "SpeakerDiarization", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create buffer"])
        }

        try audioFile.read(into: buffer)

        // Convert to 16kHz mono if needed
        let targetSampleRate: Double = 16000
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: targetSampleRate,
            channels: 1,
            interleaved: false
        ) else {
            throw NSError(domain: "SpeakerDiarization", code: 4, userInfo: [NSLocalizedDescriptionKey: "Could not create target format"])
        }

        guard let converter = AVAudioConverter(from: format, to: targetFormat) else {
            throw NSError(domain: "SpeakerDiarization", code: 5, userInfo: [NSLocalizedDescriptionKey: "Could not create audio converter"])
        }

        let convertedFrameCount = AVAudioFrameCount(Double(frameCount) * targetSampleRate / format.sampleRate)
        guard let convertedBuffer = AVAudioPCMBuffer(
            pcmFormat: converter.outputFormat,
            frameCapacity: convertedFrameCount
        ) else {
            throw NSError(domain: "SpeakerDiarization", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not create converted buffer"])
        }

        var error: NSError?
        converter.convert(to: convertedBuffer, error: &error) { inNumPackets, outStatus in
            outStatus.pointee = .haveData
            return buffer
        }

        if let error = error {
            throw error
        }

        // Extract float samples
        guard let floatData = convertedBuffer.floatChannelData else {
            throw NSError(domain: "SpeakerDiarization", code: 3, userInfo: [NSLocalizedDescriptionKey: "Could not get float data"])
        }

        let samplesPointer = floatData[0]
        let samplesCount = Int(convertedBuffer.frameLength)
        let samples = Array(UnsafeBufferPointer(start: samplesPointer, count: samplesCount))
        return samples
    }

    /// Applies speaker labels to transcript segments based on diarization results
    /// - Parameters:
    ///   - transcriptSegments: Array of transcript segments with timestamps
    ///   - speakerSegments: Array of speaker segments from diarization
    /// - Returns: Transcript segments with speaker labels applied
    func applySpeakerLabels(
        transcriptSegments: [TranscriptSegment],
        speakerSegments: [SpeakerSegment]
    ) -> [TranscriptSegment] {
        var labeledSegments = transcriptSegments

        for i in 0..<labeledSegments.count {
            let segment = labeledSegments[i]

            // Find the speaker segment that best overlaps with this transcript segment
            let matchingSpeaker = findBestMatchingSpeaker(
                for: segment,
                in: speakerSegments
            )

            if let speaker = matchingSpeaker {
                labeledSegments[i].speaker = formatSpeakerLabel(speaker.speakerID)
            }
        }

        return labeledSegments
    }

    /// Finds the speaker segment that best overlaps with a transcript segment
    /// - Parameters:
    ///   - transcriptSegment: The transcript segment to match
    ///   - speakerSegments: Available speaker segments
    /// - Returns: The best matching speaker segment, if any
    private func findBestMatchingSpeaker(
        for transcriptSegment: TranscriptSegment,
        in speakerSegments: [SpeakerSegment]
    ) -> SpeakerSegment? {
        var bestMatch: SpeakerSegment?
        var maxOverlap: TimeInterval = 0

        for speakerSegment in speakerSegments {
            let overlap = calculateOverlap(
                transcriptStart: transcriptSegment.startTime,
                transcriptEnd: transcriptSegment.endTime,
                speakerStart: speakerSegment.startTime,
                speakerEnd: speakerSegment.endTime
            )

            if overlap > maxOverlap {
                maxOverlap = overlap
                bestMatch = speakerSegment
            }
        }

        return bestMatch
    }

    /// Calculates the overlap between two time ranges
    private func calculateOverlap(
        transcriptStart: TimeInterval,
        transcriptEnd: TimeInterval,
        speakerStart: TimeInterval,
        speakerEnd: TimeInterval
    ) -> TimeInterval {
        let overlapStart = max(transcriptStart, speakerStart)
        let overlapEnd = min(transcriptEnd, speakerEnd)
        return max(0, overlapEnd - overlapStart)
    }

    /// Formats a speaker ID into a readable label
    /// - Parameter speakerID: The speaker ID from diarization
    /// - Returns: Formatted speaker label (e.g., "Speaker 1", "Speaker 2")
    private func formatSpeakerLabel(_ speakerID: Int) -> String {
        return "Speaker \(speakerID + 1)"
    }
}

/// Represents a segment of audio with speaker identification
struct SpeakerSegment {
    let startTime: TimeInterval
    let endTime: TimeInterval
    let speakerID: Int

    var duration: TimeInterval {
        return endTime - startTime
    }
}
