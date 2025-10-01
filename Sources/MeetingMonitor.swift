import Cocoa
import Foundation

protocol MeetingMonitorDelegate: AnyObject {
    func zoomCallStarted()
    func zoomCallEnded()
}

class MeetingMonitor {
    weak var delegate: MeetingMonitorDelegate?
    private var timer: Timer?
    private var isZoomCallActive = false
    private var lastZoomWindowCount = 0

    init(delegate: MeetingMonitorDelegate?) {
        self.delegate = delegate
    }

    func startMonitoring() {
        // Check every 3 seconds for Zoom calls
        timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.checkZoomStatus()
        }
        timer?.fire() // Check immediately
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    private func checkZoomStatus() {
        let workspace = NSWorkspace.shared
        let zoomApps = workspace.runningApplications.filter {
            $0.bundleIdentifier == "us.zoom.xos" || $0.localizedName?.contains("zoom") == true
        }

        guard let zoomApp = zoomApps.first, !zoomApp.isTerminated else {
            if isZoomCallActive {
                isZoomCallActive = false
                delegate?.zoomCallEnded()
            }
            return
        }

        // Detect if Zoom is in a call by checking window titles
        // This is a heuristic: when in a meeting, Zoom typically has multiple windows
        let callDetected = detectZoomCall(zoomApp: zoomApp)

        if callDetected && !isZoomCallActive {
            isZoomCallActive = true
            delegate?.zoomCallStarted()
        } else if !callDetected && isZoomCallActive {
            isZoomCallActive = false
            delegate?.zoomCallEnded()
        }
    }

    private func detectZoomCall(zoomApp: NSRunningApplication) -> Bool {
        // Use AXUIElement to check if Zoom has meeting-related windows
        let appElement = AXUIElementCreateApplication(zoomApp.processIdentifier)
        var windowsRef: CFTypeRef?

        let result = AXUIElementCopyAttributeValue(
            appElement,
            kAXWindowsAttribute as CFString,
            &windowsRef
        )

        guard result == .success,
              let windows = windowsRef as? [AXUIElement],
              windows.count > 0 else {
            return false
        }

        // Heuristic: Zoom in a call typically has 2+ windows (main + meeting)
        // Also check for window titles containing "Zoom Meeting"
        for window in windows {
            var titleRef: CFTypeRef?
            let titleResult = AXUIElementCopyAttributeValue(
                window,
                kAXTitleAttribute as CFString,
                &titleRef
            )

            if titleResult == .success,
               let title = titleRef as? String,
               (title.contains("Zoom Meeting") || title.contains("meeting") || title.lowercased().contains("zoom meeting")) {
                return true
            }
        }

        // Fallback: multiple windows might indicate a call
        return windows.count >= 2
    }

    deinit {
        stopMonitoring()
    }
}
