# Meeting Recorder

Automatic meeting recording, transcription, and notes generation for macOS.

## Features

- 🎙️ **Automatic Recording**: Detects when Zoom calls start and automatically begins recording
- 📝 **Local Transcription**: Uses Whisper.cpp for privacy-focused, local speech-to-text
- 🤖 **AI-Powered Notes**: Generates structured meeting notes with action items using LLM
- ✅ **Action Item Detection**: Automatically identifies tasks assigned to you
- 🔒 **Privacy-First**: All transcription happens locally on your Mac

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
2. **Key Discussion Points**: Main topics covered
3. **Decisions Made**: Important conclusions
4. **Action Items**: Tasks with assignees (your tasks marked with **[YOU]**)

## How It Works

1. **Detection**: Monitors for Zoom windows indicating an active call
2. **Recording**: Captures system audio via ScreenCaptureKit
3. **Transcription**: Processes audio locally with Whisper.cpp (base.en model)
4. **Analysis**: Sends transcript to LLM for structured note generation
5. **Notification**: Alerts when notes are ready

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

## Future Enhancements

- [ ] Support for Slack, Google Meet, Microsoft Teams
- [ ] Apple Reminders integration for action items
- [ ] Custom note templates
- [ ] Meeting calendar integration
- [ ] Speaker diarization (who said what)

## Privacy

- All audio transcription happens **locally** on your Mac
- Audio files are stored only on your computer
- Only transcripts (not audio) are sent to LLM APIs for note generation
- You control all data retention

## License

MIT
