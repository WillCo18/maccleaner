import SwiftUI

/// Main application view
struct ContentView: View {
    @StateObject private var appScanner = AppScanner()
    @StateObject private var fileMonitor = FileSystemMonitor()

    @State private var selectedApp: AppInfo?
    @State private var searchText = ""
    @State private var relatedFiles: [FileItem] = []
    @State private var selectedFiles = Set<FileItem>()
    @State private var isAnalyzing = false
    @State private var showDeleteConfirmation = false
    @State private var deleteError: String?

    private let fileDetector = FileDetector()
    private let uninstallService = UninstallService()

    var body: some View {
        NavigationSplitView {
            // Sidebar - Apps list
            VStack(spacing: 0) {
                AppListView(
                    apps: appScanner.installedApps,
                    selectedApp: $selectedApp,
                    searchText: $searchText
                )

                Divider()

                // Smart Monitor Controls
                HStack {
                    Image(systemName: fileMonitor.isMonitoring ? "record.circle.fill" : "record.circle")
                        .foregroundColor(fileMonitor.isMonitoring ? .red : .secondary)

                    Text(fileMonitor.isMonitoring ? "Monitoring" : "Smart Monitor")
                        .font(.caption)

                    Spacer()

                    Button(fileMonitor.isMonitoring ? "Stop" : "Start") {
                        toggleMonitoring()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding(8)
                .background(Color(NSColor.controlBackgroundColor))
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    Button(action: refreshApps) {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .disabled(appScanner.isScanning)
                }
            }
        } detail: {
            // Detail view
            if isAnalyzing {
                VStack {
                    ProgressView()
                    Text("Analyzing...")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let app = selectedApp, !relatedFiles.isEmpty {
                VStack(spacing: 0) {
                    // App header
                    HStack(spacing: 16) {
                        if let icon = app.icon {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 64, height: 64)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(app.name)
                                .font(.title)

                            if let bundleID = app.bundleIdentifier {
                                Text(bundleID)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            if let version = app.version {
                                Text("Version \(version)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))

                    Divider()

                    // Files list
                    FileListView(
                        files: relatedFiles,
                        selectedFiles: $selectedFiles,
                        totalSize: uninstallService.calculateTotalSize(relatedFiles)
                    )

                    Divider()

                    // Action buttons
                    HStack {
                        Button("Select All") {
                            selectedFiles = Set(relatedFiles)
                        }
                        .disabled(selectedFiles.count == relatedFiles.count)

                        Button("Deselect All") {
                            selectedFiles.removeAll()
                        }
                        .disabled(selectedFiles.isEmpty)

                        Spacer()

                        if let error = deleteError {
                            Text(error)
                                .foregroundColor(.red)
                                .font(.caption)
                        }

                        Button("Move to Trash") {
                            showDeleteConfirmation = true
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(selectedFiles.isEmpty)
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                }
            } else {
                // Drop zone
                DropZoneView { url in
                    analyzeDroppedApp(url)
                }
            }
        }
        .alert("Confirm Deletion", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Move to Trash", role: .destructive) {
                deleteSelectedFiles()
            }
        } message: {
            let selectedSize = uninstallService.calculateTotalSize(Array(selectedFiles))
            Text("Are you sure you want to move \(selectedFiles.count) items (\(uninstallService.formatSize(selectedSize))) to the Trash?")
        }
        .task {
            await appScanner.scanForApplications()
        }
        .onChange(of: selectedApp) { _, newApp in
            if let app = newApp {
                analyzeApp(app)
            } else {
                relatedFiles.removeAll()
                selectedFiles.removeAll()
            }
        }
    }

    private func refreshApps() {
        Task {
            await appScanner.scanForApplications()
        }
    }

    private func analyzeApp(_ app: AppInfo) {
        Task {
            isAnalyzing = true
            deleteError = nil

            let files = await fileDetector.findRelatedFiles(for: app)
            relatedFiles = files
            selectedFiles = Set(files) // Select all by default

            isAnalyzing = false
        }
    }

    private func analyzeDroppedApp(_ url: URL) {
        Task {
            isAnalyzing = true
            deleteError = nil

            let (app, files) = await fileDetector.analyzeApp(at: url)
            if let app = app {
                selectedApp = app
                relatedFiles = files
                selectedFiles = Set(files)
            }

            isAnalyzing = false
        }
    }

    private func deleteSelectedFiles() {
        Task {
            do {
                try await uninstallService.moveToTrash(Array(selectedFiles))

                // Refresh the view
                if let app = selectedApp {
                    let files = await fileDetector.findRelatedFiles(for: app)
                    relatedFiles = files
                    selectedFiles.removeAll()

                    if relatedFiles.isEmpty {
                        selectedApp = nil
                        await appScanner.scanForApplications()
                    }
                }

                deleteError = nil
            } catch let error as UninstallService.UninstallError {
                deleteError = error.localizedDescription
            } catch {
                deleteError = "An unexpected error occurred"
            }
        }
    }

    private func toggleMonitoring() {
        if fileMonitor.isMonitoring {
            fileMonitor.stopMonitoring()
        } else {
            fileMonitor.startMonitoring()
        }
    }
}
