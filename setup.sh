#!/bin/bash

set -e

echo "🎙️  Meeting Recorder Setup"
echo "=========================="
echo ""

# Check if we're in the right directory
if [ ! -f "Package.swift" ]; then
    echo "❌ Error: Please run this script from the MeetingRecorder directory"
    exit 1
fi

# Check for whisper.cpp
if [ ! -d "whisper.cpp" ]; then
    echo "✅ Whisper.cpp already set up"
else
    echo "ℹ️  Whisper.cpp found"
fi

# Check for whisper model
if [ ! -f "whisper.cpp/models/ggml-base.en.bin" ]; then
    echo "⚠️  Whisper model not found"
    echo "   The model should be at: whisper.cpp/models/ggml-base.en.bin"
else
    echo "✅ Whisper model found"
fi

# Build the project
echo ""
echo "🔨 Building MeetingRecorder for arm64..."
swift build -c release --arch arm64

if [ $? -eq 0 ]; then
    echo "✅ Build successful!"
    echo ""
    echo "🧪 Running tests..."
    swift test
    echo ""
    echo "📋 Next steps:"
    echo ""
    echo "1. Set up API key (optional but recommended):"
    echo "   export ANTHROPIC_API_KEY='your-key-here'"
    echo "   # OR"
    echo "   export OPENAI_API_KEY='your-key-here'"
    echo ""
    echo "2. Run the app:"
    echo "   swift run"
    echo "   # OR"
    echo "   .build/release/MeetingRecorder"
    echo ""
    echo "3. Grant permissions when prompted:"
    echo "   - Screen Recording (for system audio capture)"
    echo "   - Microphone (fallback recording)"
    echo "   - Accessibility (for Zoom detection)"
    echo ""
    echo "4. Start a Zoom call to test automatic recording!"
    echo ""
    echo "📁 Output files will be saved to:"
    echo "   ~/MeetingRecorder/Recordings/ (audio files)"
    echo "   ~/MeetingRecorder/Notes/ (meeting notes)"
    echo ""
else
    echo "❌ Build failed. Please check the errors above."
    exit 1
fi
