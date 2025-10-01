import XCTest
@testable import MeetingRecorder

final class SpeakerDiarizationTests: XCTestCase {

    func testSpeakerSegmentCreation() {
        let segment = SpeakerSegment(
            startTime: 0.0,
            endTime: 10.0,
            speakerID: 0
        )

        XCTAssertEqual(segment.startTime, 0.0)
        XCTAssertEqual(segment.endTime, 10.0)
        XCTAssertEqual(segment.speakerID, 0)
        XCTAssertEqual(segment.duration, 10.0)
    }

    func testApplySpeakerLabelsSimple() {
        let diarizer = SpeakerDiarization()

        let transcriptSegments = [
            TranscriptSegment(startTime: 0, endTime: 5, text: "Hello", speaker: nil),
            TranscriptSegment(startTime: 5, endTime: 10, text: "World", speaker: nil)
        ]

        let speakerSegments = [
            SpeakerSegment(startTime: 0, endTime: 5, speakerID: 0),
            SpeakerSegment(startTime: 5, endTime: 10, speakerID: 1)
        ]

        let labeled = diarizer.applySpeakerLabels(
            transcriptSegments: transcriptSegments,
            speakerSegments: speakerSegments
        )

        XCTAssertEqual(labeled.count, 2)
        XCTAssertEqual(labeled[0].speaker, "Speaker 1")
        XCTAssertEqual(labeled[1].speaker, "Speaker 2")
    }

    func testApplySpeakerLabelsWithOverlap() {
        let diarizer = SpeakerDiarization()

        let transcriptSegments = [
            TranscriptSegment(startTime: 0, endTime: 6, text: "Hello", speaker: nil),
            TranscriptSegment(startTime: 6, endTime: 12, text: "World", speaker: nil)
        ]

        // Speaker segments slightly misaligned
        let speakerSegments = [
            SpeakerSegment(startTime: 0, endTime: 5, speakerID: 0),
            SpeakerSegment(startTime: 5, endTime: 15, speakerID: 1)
        ]

        let labeled = diarizer.applySpeakerLabels(
            transcriptSegments: transcriptSegments,
            speakerSegments: speakerSegments
        )

        XCTAssertEqual(labeled.count, 2)
        // First transcript segment should match speaker 0 (more overlap)
        XCTAssertEqual(labeled[0].speaker, "Speaker 1")
        // Second transcript segment should match speaker 1 (complete overlap)
        XCTAssertEqual(labeled[1].speaker, "Speaker 2")
    }

    func testApplySpeakerLabelsWithNoMatch() {
        let diarizer = SpeakerDiarization()

        let transcriptSegments = [
            TranscriptSegment(startTime: 0, endTime: 5, text: "Hello", speaker: nil)
        ]

        // Speaker segments don't overlap
        let speakerSegments = [
            SpeakerSegment(startTime: 10, endTime: 15, speakerID: 0)
        ]

        let labeled = diarizer.applySpeakerLabels(
            transcriptSegments: transcriptSegments,
            speakerSegments: speakerSegments
        )

        XCTAssertEqual(labeled.count, 1)
        // Should still have a segment but with no speaker or default speaker
        XCTAssertNotNil(labeled[0])
    }

    func testApplySpeakerLabelsMultipleSpeakers() {
        let diarizer = SpeakerDiarization()

        let transcriptSegments = [
            TranscriptSegment(startTime: 0, endTime: 3, text: "One", speaker: nil),
            TranscriptSegment(startTime: 3, endTime: 6, text: "Two", speaker: nil),
            TranscriptSegment(startTime: 6, endTime: 9, text: "Three", speaker: nil),
            TranscriptSegment(startTime: 9, endTime: 12, text: "Four", speaker: nil)
        ]

        let speakerSegments = [
            SpeakerSegment(startTime: 0, endTime: 3, speakerID: 0),
            SpeakerSegment(startTime: 3, endTime: 6, speakerID: 1),
            SpeakerSegment(startTime: 6, endTime: 9, speakerID: 0),
            SpeakerSegment(startTime: 9, endTime: 12, speakerID: 2)
        ]

        let labeled = diarizer.applySpeakerLabels(
            transcriptSegments: transcriptSegments,
            speakerSegments: speakerSegments
        )

        XCTAssertEqual(labeled.count, 4)
        XCTAssertEqual(labeled[0].speaker, "Speaker 1") // Speaker ID 0
        XCTAssertEqual(labeled[1].speaker, "Speaker 2") // Speaker ID 1
        XCTAssertEqual(labeled[2].speaker, "Speaker 1") // Speaker ID 0 again
        XCTAssertEqual(labeled[3].speaker, "Speaker 3") // Speaker ID 2
    }
}
