import Foundation

/// Represents a segment of transcribed audio with timing and speaker information
struct TranscriptSegment {
    let startTime: TimeInterval
    let endTime: TimeInterval
    let text: String
    var speaker: String? = nil

    var duration: TimeInterval {
        return endTime - startTime
    }

    /// Formats the segment as a readable string
    func formatted() -> String {
        let speakerLabel = speaker ?? "Unknown"
        let timeString = formatTime(startTime)
        return "[\(timeString)] \(speakerLabel): \(text)"
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

/// Represents a complete transcript with speaker-labeled segments
struct SpeakerLabeledTranscript {
    let segments: [TranscriptSegment]
    let totalDuration: TimeInterval

    /// Returns the full transcript as plain text
    var plainText: String {
        return segments.map { $0.text }.joined(separator: " ")
    }

    /// Returns the transcript formatted with speaker labels and timestamps
    var formattedText: String {
        return segments.map { $0.formatted() }.joined(separator: "\n")
    }

    /// Groups consecutive segments by the same speaker
    var groupedBySpeaker: [(speaker: String, segments: [TranscriptSegment])] {
        var grouped: [(String, [TranscriptSegment])] = []
        var currentSpeaker: String?
        var currentSegments: [TranscriptSegment] = []

        for segment in segments {
            let speaker = segment.speaker ?? "Unknown"

            if speaker == currentSpeaker {
                currentSegments.append(segment)
            } else {
                if let current = currentSpeaker, !currentSegments.isEmpty {
                    grouped.append((current, currentSegments))
                }
                currentSpeaker = speaker
                currentSegments = [segment]
            }
        }

        // Add the last group
        if let current = currentSpeaker, !currentSegments.isEmpty {
            grouped.append((current, currentSegments))
        }

        return grouped
    }
}
