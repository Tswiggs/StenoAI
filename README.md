# Meeting Recorder

Automatic meeting recording, transcription, and notes generation for macOS.

## Features

- 🎙️ **Automatic Recording**: Detects when Zoom calls start and automatically begins recording
- 📝 **Local Transcription**: Uses Whisper.cpp for privacy-focused, local speech-to-text
- 👥 **Speaker Diarization**: Identifies and labels different speakers using FluidAudio
- 🤖 **AI-Powered Notes**: Generates structured meeting notes with action items using LLM
- ✅ **Action Item Detection**: Automatically identifies tasks assigned to you
- 🔒 **Privacy-First**: All transcription and diarization happens locally on your Mac

## Requirements

- macOS 13.0 or later
- Swift 5.9+
- Screen Recording permission
- Microphone permission

## Setup

1. **Clone and Build**
   ```bash
   cd ~/MeetingRecorder
   make build
   ```

2. **Set API Key** (Optional but recommended)

   For automatic note generation, set one of these environment variables:
   ```bash
   export ANTHROPIC_API_KEY="your-claude-api-key"
   # OR
   export OPENAI_API_KEY="your-openai-api-key"
   ```

   Add to your `~/.zshrc` or `~/.bash_profile` to persist.

3. **Grant Permissions**

   On first run, macOS will prompt for:
   - Screen Recording permission (to capture system audio)
   - Microphone permission (fallback recording)
   - Accessibility permission (to monitor Zoom)

## Usage

### Run the App
```bash
make run
# OR
swift run
```

The app runs in the menu bar. You'll see:
- **Idle**: Waiting for Zoom call
- **Recording**: Currently recording a meeting
- **Processing**: Transcribing and generating notes

### Output Files

All files are saved to `~/MeetingRecorder/`:
- **Recordings/**: Raw audio files (WAV format)
- **Notes/**: Generated meeting notes (Markdown format)

### Meeting Notes Format

Generated notes include:
1. **Meeting Summary**: Overview of the discussion
2. **Participants**: List of identified speakers
3. **Key Discussion Points**: Main topics covered (with speaker attribution)
4. **Decisions Made**: Important conclusions
5. **Action Items**: Tasks with assignees (your tasks marked with **[YOU]**)

## How It Works

1. **Detection**: Monitors for Zoom windows indicating an active call
2. **Recording**: Captures system audio via ScreenCaptureKit
3. **Speaker Diarization**: Identifies different speakers using FluidAudio's CoreML models
4. **Transcription**: Processes audio locally with Whisper.cpp (base.en model) with timestamps
5. **Speaker Labeling**: Maps transcript segments to identified speakers
6. **Analysis**: Sends speaker-labeled transcript to LLM for structured note generation
7. **Notification**: Alerts when notes are ready

## Troubleshooting

### No audio captured
- Ensure Screen Recording permission is granted in System Settings > Privacy & Security
- Check that Zoom audio is working (not muted)

### Transcription failed
- Verify Whisper model exists at `~/MeetingRecorder/whisper.cpp/models/ggml-base.en.bin`
- Check audio file was created in `~/MeetingRecorder/Recordings/`

### No notes generated
- If no API key is set, you'll get a basic transcript instead of structured notes
- Check your API key is valid and has sufficient credits
- Review console output for API errors

### Architecture errors (arm64)
- Ensure you're building for arm64: `swift build --arch arm64`
- Run `make clean && make build` to rebuild from scratch
- Verify tests pass: `swift test`

## Testing

Run the comprehensive test suite:
```bash
# Run all tests
swift test

# Or use make
make test
```

Test coverage includes:
- **TranscriptSegment**: Segment creation, formatting, speaker grouping
- **SpeakerDiarization**: Speaker labeling, overlap handling
- **WhisperTranscriber**: SRT parsing, timestamp conversion
- **NotesGenerator**: Local notes generation, formatting
- **Integration**: End-to-end pipeline testing

See [Tests/README.md](Tests/README.md) for detailed test documentation.

## Future Enhancements

- [ ] Support for Slack, Google Meet, Microsoft Teams
- [ ] Apple Reminders integration for action items
- [ ] Custom note templates
- [ ] Meeting calendar integration
- [x] ~~Speaker diarization (who said what)~~ ✅ Implemented!

## Privacy

- All audio transcription and speaker diarization happens **locally** on your Mac
- Audio files are stored only on your computer
- Only transcripts (not audio) are sent to LLM APIs for note generation
- Speaker identification is performed entirely on-device using CoreML
- You control all data retention

## License

MIT
