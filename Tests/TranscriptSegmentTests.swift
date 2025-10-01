import XCTest
@testable import MeetingRecorder

final class TranscriptSegmentTests: XCTestCase {

    func testTranscriptSegmentCreation() {
        let segment = TranscriptSegment(
            startTime: 0.0,
            endTime: 5.0,
            text: "Hello world",
            speaker: "Speaker 1"
        )

        XCTAssertEqual(segment.startTime, 0.0)
        XCTAssertEqual(segment.endTime, 5.0)
        XCTAssertEqual(segment.text, "Hello world")
        XCTAssertEqual(segment.speaker, "Speaker 1")
        XCTAssertEqual(segment.duration, 5.0)
    }

    func testTranscriptSegmentFormatting() {
        let segment = TranscriptSegment(
            startTime: 65.0,
            endTime: 70.0,
            text: "This is a test",
            speaker: "Speaker 2"
        )

        let formatted = segment.formatted()
        XCTAssertTrue(formatted.contains("[01:05]"))
        XCTAssertTrue(formatted.contains("Speaker 2"))
        XCTAssertTrue(formatted.contains("This is a test"))
    }

    func testSpeakerLabeledTranscriptPlainText() {
        let segments = [
            TranscriptSegment(startTime: 0, endTime: 5, text: "Hello", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 5, endTime: 10, text: "World", speaker: "Speaker 2")
        ]

        let transcript = SpeakerLabeledTranscript(segments: segments, totalDuration: 10.0)

        XCTAssertEqual(transcript.plainText, "Hello World")
        XCTAssertEqual(transcript.totalDuration, 10.0)
        XCTAssertEqual(transcript.segments.count, 2)
    }

    func testSpeakerLabeledTranscriptGrouping() {
        let segments = [
            TranscriptSegment(startTime: 0, endTime: 5, text: "Hello", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 5, endTime: 10, text: "there", speaker: "Speaker 1"),
            TranscriptSegment(startTime: 10, endTime: 15, text: "everyone", speaker: "Speaker 2"),
            TranscriptSegment(startTime: 15, endTime: 20, text: "today", speaker: "Speaker 2"),
            TranscriptSegment(startTime: 20, endTime: 25, text: "thanks", speaker: "Speaker 1")
        ]

        let transcript = SpeakerLabeledTranscript(segments: segments, totalDuration: 25.0)
        let grouped = transcript.groupedBySpeaker

        XCTAssertEqual(grouped.count, 3) // Speaker 1, Speaker 2, Speaker 1 again
        XCTAssertEqual(grouped[0].speaker, "Speaker 1")
        XCTAssertEqual(grouped[0].segments.count, 2)
        XCTAssertEqual(grouped[1].speaker, "Speaker 2")
        XCTAssertEqual(grouped[1].segments.count, 2)
        XCTAssertEqual(grouped[2].speaker, "Speaker 1")
        XCTAssertEqual(grouped[2].segments.count, 1)
    }
}
