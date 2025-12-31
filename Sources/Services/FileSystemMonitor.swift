import Foundation

/// Monitor file system changes to track new app installations
@MainActor
class FileSystemMonitor: ObservableObject {
    @Published var isMonitoring = false
    @Published var detectedChanges: [URL] = []

    nonisolated(unsafe) private var eventStream: FSEventStreamRef?
    private let monitoredPaths: [String]
    private var baselineFiles: Set<URL> = []

    init() {
        let homeDir = NSHomeDirectory()
        // Paths to monitor for new app installations
        self.monitoredPaths = [
            "/Applications",
            "\(homeDir)/Applications",
            "\(homeDir)/Library/Application Support",
            "\(homeDir)/Library/Caches",
            "\(homeDir)/Library/Preferences"
        ]
    }

    /// Start monitoring file system changes
    func startMonitoring() {
        guard !isMonitoring else { return }

        // Take a baseline snapshot
        captureBaseline()

        isMonitoring = true
        detectedChanges.removeAll()

        // Create FSEvents stream
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )

        let callback: FSEventStreamCallback = { (
            streamRef: ConstFSEventStreamRef,
            clientCallBackInfo: UnsafeMutableRawPointer?,
            numEvents: Int,
            eventPaths: UnsafeMutableRawPointer,
            eventFlags: UnsafePointer<FSEventStreamEventFlags>,
            eventIds: UnsafePointer<FSEventStreamEventId>
        ) in
            guard let info = clientCallBackInfo else { return }
            let monitor = Unmanaged<FileSystemMonitor>.fromOpaque(info).takeUnretainedValue()

            let paths = unsafeBitCast(eventPaths, to: NSArray.self) as! [String]

            Task { @MainActor in
                for path in paths {
                    let url = URL(fileURLWithPath: path)
                    if !monitor.detectedChanges.contains(url) {
                        monitor.detectedChanges.append(url)
                    }
                }
            }
        }

        let pathsToWatch = monitoredPaths as CFArray
        eventStream = FSEventStreamCreate(
            kCFAllocatorDefault,
            callback,
            &context,
            pathsToWatch,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            1.0, // Latency in seconds
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents)
        )

        if let stream = eventStream {
            FSEventStreamScheduleWithRunLoop(stream, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            FSEventStreamStart(stream)
        }
    }

    /// Stop monitoring
    func stopMonitoring() {
        guard isMonitoring else { return }

        if let stream = eventStream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
            eventStream = nil
        }

        isMonitoring = false
    }

    /// Capture baseline file state
    private func captureBaseline() {
        baselineFiles.removeAll()
        let fileManager = FileManager.default

        for path in monitoredPaths {
            let url = URL(fileURLWithPath: path)
            guard fileManager.fileExists(atPath: path) else { continue }

            if let enumerator = fileManager.enumerator(at: url, includingPropertiesForKeys: nil) {
                for case let fileURL as URL in enumerator {
                    baselineFiles.insert(fileURL)
                }
            }
        }
    }

    /// Get new files created since monitoring started
    func getNewFiles() -> Set<URL> {
        let fileManager = FileManager.default
        var currentFiles: Set<URL> = []

        for path in monitoredPaths {
            let url = URL(fileURLWithPath: path)
            guard fileManager.fileExists(atPath: path) else { continue }

            if let enumerator = fileManager.enumerator(at: url, includingPropertiesForKeys: nil) {
                for case let fileURL as URL in enumerator {
                    currentFiles.insert(fileURL)
                }
            }
        }

        return currentFiles.subtracting(baselineFiles)
    }

    deinit {
        // Stop monitoring synchronously
        if let stream = eventStream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
        }
    }
}
