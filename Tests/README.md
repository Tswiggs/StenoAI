# StenoAI Test Suite

Comprehensive test suite for verifying core functionality of the meeting recorder.

## Running Tests

```bash
# Run all tests
swift test

# Or use make
make test
```

## Test Coverage

### TranscriptSegmentTests
- ✅ Segment creation with timestamps and speakers
- ✅ Formatting with speaker labels and timestamps
- ✅ Plain text extraction from labeled transcripts
- ✅ Speaker grouping for consecutive segments

### SpeakerDiarizationTests
- ✅ Speaker segment creation
- ✅ Applying speaker labels to transcript segments
- ✅ Handling overlapping speaker/transcript segments
- ✅ Multiple speaker identification
- ✅ No match scenarios

### WhisperTranscriberTests
- ✅ SRT format parsing (basic)
- ✅ SRT parsing with hours/minutes/seconds
- ✅ Multiline text handling
- ✅ Empty text segment filtering
- ✅ Timestamp conversion to TimeInterval

### NotesGeneratorTests
- ✅ Local notes generation (no API)
- ✅ Duration formatting
- ✅ Multiple speaker handling
- ✅ Participant list extraction

### IntegrationTests
- ✅ End-to-end pipeline with mock data
- ✅ Speaker grouping in transcripts
- ✅ Transcript formatting with timestamps

## Test Structure

Tests use XCTest framework and mock data to verify:
- **Unit tests**: Individual component functionality
- **Integration tests**: Full pipeline flow without actual audio/API calls

## Architecture Testing Strategy

All tests are designed to run on **arm64 (Apple Silicon)** architecture.

The build system explicitly targets arm64:
```bash
swift build --arch arm64
```

## CI/CD

Tests run automatically on:
- Local development via `make test`
- Setup script via `./setup.sh`

## Adding New Tests

1. Create test file in `Tests/` directory
2. Import `@testable import MeetingRecorder`
3. Extend `XCTestCase`
4. Prefix test methods with `test`

Example:
```swift
import XCTest
@testable import MeetingRecorder

final class MyFeatureTests: XCTestCase {
    func testMyFeature() {
        // Your test here
        XCTAssertTrue(true)
    }
}
```
