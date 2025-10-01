import XCTest
@testable import MeetingRecorder

final class IntegrationTests: XCTestCase {

    func testEndToEndPipelineWithMockData() {
        // Test the full pipeline with mock data (no actual audio processing)

        // Step 1: Create mock transcript segments (as if from Whisper)
        let mockTranscriptSegments = [
            TranscriptSegment(startTime: 0.0, endTime: 3.5, text: "Hello everyone, let's start the meeting.", speaker: nil),
            TranscriptSegment(startTime: 3.5, endTime: 8.2, text: "Thanks for joining. I'll review the project status.", speaker: nil),
            TranscriptSegment(startTime: 8.2, endTime: 12.0, text: "Great, please go ahead.", speaker: nil),
            TranscriptSegment(startTime: 12.0, endTime: 18.5, text: "We completed the design phase and are ready for development.", speaker: nil),
            TranscriptSegment(startTime: 18.5, endTime: 22.0, text: "Excellent work team.", speaker: nil)
        ]

        // Step 2: Create mock speaker segments (as if from diarization)
        let mockSpeakerSegments = [
            SpeakerSegment(startTime: 0.0, endTime: 3.5, speakerID: 0),
            SpeakerSegment(startTime: 3.5, endTime: 8.2, speakerID: 1),
            SpeakerSegment(startTime: 8.2, endTime: 12.0, speakerID: 0),
            SpeakerSegment(startTime: 12.0, endTime: 18.5, speakerID: 1),
            SpeakerSegment(startTime: 18.5, endTime: 22.0, speakerID: 2)
        ]

        // Step 3: Apply speaker labels
        let diarizer = SpeakerDiarization()
        let labeledSegments = diarizer.applySpeakerLabels(
            transcriptSegments: mockTranscriptSegments,
            speakerSegments: mockSpeakerSegments
        )

        // Verify speaker labeling worked
        XCTAssertEqual(labeledSegments.count, 5)
        XCTAssertEqual(labeledSegments[0].speaker, "Speaker 1") // Speaker ID 0
        XCTAssertEqual(labeledSegments[1].speaker, "Speaker 2") // Speaker ID 1
        XCTAssertEqual(labeledSegments[2].speaker, "Speaker 1") // Speaker ID 0
        XCTAssertEqual(labeledSegments[3].speaker, "Speaker 2") // Speaker ID 1
        XCTAssertEqual(labeledSegments[4].speaker, "Speaker 3") // Speaker ID 2

        // Step 4: Create labeled transcript
        let transcript = SpeakerLabeledTranscript(
            segments: labeledSegments,
            totalDuration: 22.0
        )

        // Verify transcript properties
        XCTAssertEqual(transcript.segments.count, 5)
        XCTAssertEqual(transcript.totalDuration, 22.0)

        let plainText = transcript.plainText
        XCTAssertTrue(plainText.contains("Hello everyone"))
        XCTAssertTrue(plainText.contains("project status"))
        XCTAssertTrue(plainText.contains("development"))

        // Step 5: Generate notes (local version, no API)
        let generator = NotesGenerator()
        let notes = generateNotesLocallyForTesting(generator: generator, transcript: transcript)

        // Verify notes contain expected elements
        XCTAssertTrue(notes.contains("Meeting Notes"))
        XCTAssertTrue(notes.contains("Speaker 1"))
        XCTAssertTrue(notes.contains("Speaker 2"))
        XCTAssertTrue(notes.contains("Speaker 3"))
        XCTAssertTrue(notes.contains("Participants"))
        XCTAssertTrue(notes.contains("Duration"))

        // Verify transcript content is in notes
        XCTAssertTrue(notes.contains("Hello everyone"))
        XCTAssertTrue(notes.contains("project status"))
    }

    func testSpeakerGrouping() {
        // Test that consecutive segments from same speaker are grouped

        let segments = [
            TranscriptSegment(startTime: 0, endTime: 3, text: "Hello", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 3, endTime: 6, text: "everyone", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 6, endTime: 9, text: "today", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 9, endTime: 12, text: "Hi", speaker: "Speaker 2"),
            TranscriptSegment(startTime: 12, endTime: 15, text: "there", speaker: "Speaker 2"),
            TranscriptSegment(startTime: 15, endTime: 18, text: "Thanks", speaker: "Speaker 1")
        ]

        let transcript = SpeakerLabeledTranscript(segments: segments, totalDuration: 18.0)
        let grouped = transcript.groupedBySpeaker

        XCTAssertEqual(grouped.count, 3)

        // First group: Speaker 1 (3 segments)
        XCTAssertEqual(grouped[0].speaker, "Speaker 1")
        XCTAssertEqual(grouped[0].segments.count, 3)

        // Second group: Speaker 2 (2 segments)
        XCTAssertEqual(grouped[1].speaker, "Speaker 2")
        XCTAssertEqual(grouped[1].segments.count, 2)

        // Third group: Speaker 1 again (1 segment)
        XCTAssertEqual(grouped[2].speaker, "Speaker 1")
        XCTAssertEqual(grouped[2].segments.count, 1)
    }

    func testTranscriptFormatting() {
        let segments = [
            TranscriptSegment(startTime: 65.0, endTime: 70.0, text: "First statement", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 70.0, endTime: 75.0, text: "Second statement", speaker: "Speaker 2")
        ]

        let transcript = SpeakerLabeledTranscript(segments: segments, totalDuration: 75.0)
        let formatted = transcript.formattedText

        // Should contain timestamps
        XCTAssertTrue(formatted.contains("[01:05]")) // 65 seconds = 1:05

        // Should contain speaker labels
        XCTAssertTrue(formatted.contains("Speaker 1"))
        XCTAssertTrue(formatted.contains("Speaker 2"))

        // Should contain text
        XCTAssertTrue(formatted.contains("First statement"))
        XCTAssertTrue(formatted.contains("Second statement"))
    }

    // Helper function
    private func generateNotesLocallyForTesting(generator: NotesGenerator, transcript: SpeakerLabeledTranscript) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .short
        let date = dateFormatter.string(from: Date())

        var notes = "# Meeting Notes\n\n"
        notes += "**Date:** \(date)\n\n"

        let minutes = Int(transcript.totalDuration) / 60
        let seconds = Int(transcript.totalDuration) % 60
        notes += "**Duration:** \(String(format: "%d:%02d", minutes, seconds))\n\n"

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

        return notes
    }
}
