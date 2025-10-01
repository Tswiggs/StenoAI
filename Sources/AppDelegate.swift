import Cocoa
import AVFoundation

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var meetingMonitor: MeetingMonitor?
    var recordingManager: RecordingManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("Meeting Recorder started")

        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "record.circle", accessibilityDescription: "Meeting Recorder")
            button.title = " Idle"
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Status: Monitoring", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem?.menu = menu

        // Initialize managers
        recordingManager = RecordingManager()
        meetingMonitor = MeetingMonitor(delegate: self)
        meetingMonitor?.startMonitoring()

        print("Monitoring for Zoom calls...")
    }

    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

extension AppDelegate: MeetingMonitorDelegate {
    func zoomCallStarted() {
        print("Zoom call detected - starting recording")
        updateStatusBar(status: "Recording", color: .red)
        recordingManager?.startRecording()
    }

    func zoomCallEnded() {
        print("Zoom call ended - stopping recording")
        updateStatusBar(status: "Processing", color: .orange)

        Task {
            if let audioFilePath = await recordingManager?.stopRecording() {
                print("Processing recording: \(audioFilePath)")
                await processRecording(audioFilePath: audioFilePath)
            }
            updateStatusBar(status: "Idle", color: nil)
        }
    }

    private func updateStatusBar(status: String, color: NSColor?) {
        DispatchQueue.main.async { [weak self] in
            if let button = self?.statusItem?.button {
                button.title = " \(status)"
                if let color = color {
                    button.attributedTitle = NSAttributedString(
                        string: " \(status)",
                        attributes: [.foregroundColor: color]
                    )
                }
            }
        }
    }

    private func processRecording(audioFilePath: String) async {
        // Transcribe with Whisper
        print("Transcribing audio...")
        let transcriber = WhisperTranscriber()
        guard let transcript = await transcriber.transcribe(audioFilePath: audioFilePath) else {
            print("Transcription failed")
            return
        }

        print("Transcript length: \(transcript.count) characters")

        // Generate notes with LLM
        print("Generating meeting notes...")
        let notesGenerator = NotesGenerator()
        guard let notes = await notesGenerator.generateNotes(transcript: transcript) else {
            print("Notes generation failed")
            return
        }

        // Save notes
        let notesPath = saveNotes(notes: notes)
        print("Meeting notes saved to: \(notesPath)")

        // Show notification
        showNotification(notesPath: notesPath)
    }

    private func saveNotes(notes: String) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = dateFormatter.string(from: Date())

        let notesDir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("MeetingRecorder")
            .appendingPathComponent("Notes")

        try? FileManager.default.createDirectory(at: notesDir, withIntermediateDirectories: true)

        let notesPath = notesDir.appendingPathComponent("meeting_\(timestamp).md")
        try? notes.write(to: notesPath, atomically: true, encoding: .utf8)

        return notesPath.path
    }

    private func showNotification(notesPath: String) {
        let notification = NSUserNotification()
        notification.title = "Meeting Notes Ready"
        notification.informativeText = "Notes saved to: \(notesPath)"
        notification.soundName = NSUserNotificationDefaultSoundName
        NSUserNotificationCenter.default.deliver(notification)
    }
}
