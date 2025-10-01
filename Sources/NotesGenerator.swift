import Foundation

class NotesGenerator {
    private let apiKey: String?

    init() {
        // Try to get API key from environment
        self.apiKey = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"]
            ?? ProcessInfo.processInfo.environment["OPENAI_API_KEY"]
    }

    func generateNotes(transcript: SpeakerLabeledTranscript) async -> String? {
        // Check if we have an API key
        if let apiKey = apiKey, !apiKey.isEmpty {
            // Try using Claude API first
            if let notes = await generateNotesWithClaude(transcript: transcript, apiKey: apiKey) {
                return notes
            }

            // Fallback to OpenAI if Claude fails
            if let notes = await generateNotesWithOpenAI(transcript: transcript, apiKey: apiKey) {
                return notes
            }
        }

        // Fallback: Use local LLM or basic text processing
        return generateNotesLocally(transcript: transcript)
    }

    private func generateNotesWithClaude(transcript: SpeakerLabeledTranscript, apiKey: String) async -> String? {
        let url = URL(string: "https://api.anthropic.com/v1/messages")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let prompt = """
        Analyze the following meeting transcript with speaker labels and create structured meeting notes in markdown format.

        Your notes should include:
        1. **Meeting Summary** - A brief 2-3 sentence overview
        2. **Participants** - List the speakers who participated
        3. **Key Discussion Points** - Bullet points of main topics discussed, noting which speaker raised each point
        4. **Decisions Made** - Any decisions or conclusions reached
        5. **Action Items** - Specifically identify tasks assigned to anyone, marking those that appear to be assigned to the meeting participant/user with "**[YOU]**" prefix

        Format action items like this:
        - **[YOU]** Complete the design mockups by Friday
        - **[Speaker 2]** Review the API documentation
        - **[YOU]** Schedule follow-up meeting with stakeholders

        Transcript with Speaker Labels:
        \(transcript.formattedText)
        """

        let body: [String: Any] = [
            "model": "claude-3-5-sonnet-20241022",
            "max_tokens": 2000,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            return nil
        }

        request.httpBody = httpBody

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                print("Claude API request failed")
                return nil
            }

            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let content = json["content"] as? [[String: Any]],
               let text = content.first?["text"] as? String {
                return text
            }
        } catch {
            print("Error calling Claude API: \(error)")
        }

        return nil
    }

    private func generateNotesWithOpenAI(transcript: SpeakerLabeledTranscript, apiKey: String) async -> String? {
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let prompt = """
        Analyze the following meeting transcript with speaker labels and create structured meeting notes in markdown format.

        Your notes should include:
        1. **Meeting Summary** - A brief 2-3 sentence overview
        2. **Participants** - List the speakers who participated
        3. **Key Discussion Points** - Bullet points of main topics discussed, noting which speaker raised each point
        4. **Decisions Made** - Any decisions or conclusions reached
        5. **Action Items** - Specifically identify tasks assigned to anyone, marking those that appear to be assigned to the meeting participant/user with "**[YOU]**" prefix

        Format action items like this:
        - **[YOU]** Complete the design mockups by Friday
        - **[Speaker 2]** Review the API documentation
        - **[YOU]** Schedule follow-up meeting with stakeholders

        Transcript with Speaker Labels:
        \(transcript.formattedText)
        """

        let body: [String: Any] = [
            "model": "gpt-4",
            "messages": [
                ["role": "user", "content": prompt]
            ],
            "max_tokens": 2000
        ]

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            return nil
        }

        request.httpBody = httpBody

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                print("OpenAI API request failed")
                return nil
            }

            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let message = choices.first?["message"] as? [String: Any],
               let content = message["content"] as? String {
                return content
            }
        } catch {
            print("Error calling OpenAI API: \(error)")
        }

        return nil
    }

    private func generateNotesLocally(transcript: SpeakerLabeledTranscript) -> String {
        // Basic text processing fallback when no LLM is available
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .short
        let date = dateFormatter.string(from: Date())

        var notes = "# Meeting Notes\n\n"
        notes += "**Date:** \(date)\n\n"
        notes += "**Duration:** \(formatDuration(transcript.totalDuration))\n\n"

        // Extract unique speakers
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

        // Add formatted transcript with speaker labels
        notes += transcript.formattedText
        notes += "\n"

        notes += "\n\n## Action Items\n\n"
        notes += "_Please review the transcript above to identify action items._\n\n"
        notes += "⚠️ **Note:** No LLM API key found. To enable automatic note generation and action item extraction, set either:\n"
        notes += "- `ANTHROPIC_API_KEY` environment variable for Claude\n"
        notes += "- `OPENAI_API_KEY` environment variable for GPT\n"

        return notes
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
