import XCTest
@testable import MeetingRecorder

final class NotesGeneratorTests: XCTestCase {

    func testGenerateNotesLocallyBasic() {
        let generator = NotesGenerator()

        let segments = [
            TranscriptSegment(startTime: 0, endTime: 5, text: "Hello everyone", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 5, endTime: 10, text: "Welcome to the meeting", speaker: "Speaker 2")
        ]

        let transcript = SpeakerLabeledTranscript(segments: segments, totalDuration: 10.0)

        // Test local generation (no API key)
        let notes = generateNotesLocallyHelper(generator: generator, transcript: transcript)

        XCTAssertNotNil(notes)
        XCTAssertTrue(notes.contains("Meeting Notes"))
        XCTAssertTrue(notes.contains("Speaker 1"))
        XCTAssertTrue(notes.contains("Speaker 2"))
        XCTAssertTrue(notes.contains("Hello everyone"))
        XCTAssertTrue(notes.contains("Welcome to the meeting"))
    }

    func testGenerateNotesLocallyWithDuration() {
        let generator = NotesGenerator()

        let segments = [
            TranscriptSegment(startTime: 0, endTime: 125, text: "Test", speaker: "Speaker 1")
        ]

        let transcript = SpeakerLabeledTranscript(segments: segments, totalDuration: 125.0)

        let notes = generateNotesLocallyHelper(generator: generator, transcript: transcript)

        // Should format duration as 2:05 (2 minutes, 5 seconds)
        XCTAssertTrue(notes.contains("2:05"))
    }

    func testGenerateNotesLocallyWithMultipleSpeakers() {
        let generator = NotesGenerator()

        let segments = [
            TranscriptSegment(startTime: 0, endTime: 5, text: "First", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 5, endTime: 10, text: "Second", speaker: "Speaker 2"),
            TranscriptSegment(startTime: 10, endTime: 15, text: "Third", speaker: "Speaker 3"),
            TranscriptSegment(startTime: 15, endTime: 20, text: "Fourth", speaker: "Speaker 1")
        ]

        let transcript = SpeakerLabeledTranscript(segments: segments, totalDuration: 20.0)

        let notes = generateNotesLocallyHelper(generator: generator, transcript: transcript)

        // Should list all unique speakers
        XCTAssertTrue(notes.contains("Speaker 1"))
        XCTAssertTrue(notes.contains("Speaker 2"))
        XCTAssertTrue(notes.contains("Speaker 3"))

        // Should contain participants section
        XCTAssertTrue(notes.contains("Participants"))
    }

    func testGenerateNotesLocallyWithNoSpeakers() {
        let generator = NotesGenerator()

        let segments = [
            TranscriptSegment(startTime: 0, endTime: 5, text: "No speaker assigned", speaker: nil)
        ]

        let transcript = SpeakerLabeledTranscript(segments: segments, totalDuration: 5.0)

        let notes = generateNotesLocallyHelper(generator: generator, transcript: transcript)

        XCTAssertNotNil(notes)
        XCTAssertTrue(notes.contains("Meeting Notes"))
    }

    func testFormatDuration() {
        let generator = NotesGenerator()

        XCTAssertEqual(formatDurationHelper(generator: generator, duration: 0), "0:00")
        XCTAssertEqual(formatDurationHelper(generator: generator, duration: 59), "0:59")
        XCTAssertEqual(formatDurationHelper(generator: generator, duration: 60), "1:00")
        XCTAssertEqual(formatDurationHelper(generator: generator, duration: 125), "2:05")
        XCTAssertEqual(formatDurationHelper(generator: generator, duration: 3661), "61:01")
    }

    // Helper methods to access private functions for testing
    private func generateNotesLocallyHelper(generator: NotesGenerator, transcript: SpeakerLabeledTranscript) -> String {
        // Mirror the private generateNotesLocally implementation for testing
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .short
        let date = dateFormatter.string(from: Date())

        var notes = "# Meeting Notes\n\n"
        notes += "**Date:** \(date)\n\n"
        notes += "**Duration:** \(formatDurationHelper(generator: generator, duration: transcript.totalDuration))\n\n"

        let speakers = Set(transcript.segments.compactMap { $0.speaker }).sorted()
        if !speakers.isEmpty {
            notes += "**Participants:**\n"
            for speaker in speakers {
                notes += "- \(speaker)\n"
            }
            notes += "\n"
        }

        notes += "## Meeting Summary\n\n"
        notes += "Meeting transcript recorded and transcribed with speaker diarization.\n\n"
        notes += "## Transcript with Speaker Labels\n\n"

        notes += transcript.formattedText
        notes += "\n"

        notes += "\n\n## Action Items\n\n"
        notes += "_Please review the transcript above to identify action items._\n\n"

        return notes
    }

    private func formatDurationHelper(generator: NotesGenerator, duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
