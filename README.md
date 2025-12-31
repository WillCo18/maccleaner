# AppCleaner Clone

A native macOS application built with Swift and SwiftUI that helps you completely uninstall applications by finding and removing all associated files.

## Features

✅ **Drag & Drop Analysis** - Drop any .app file onto the window to analyze its related files
✅ **App Browser** - Search and browse all installed applications
✅ **Smart File Detection** - Automatically finds related files in:
- Application Support
- Caches
- Preferences
- Logs
- Containers
- Saved Application State

✅ **File Size Display** - Shows individual file sizes and total size
✅ **Safe Deletion** - Moves files to Trash (recoverable)
✅ **Smart Monitor** - Track files created during app installations (experimental)

## Requirements

- macOS 15.0 or later
- Swift 6.1.2 or later
- Xcode (for GUI app) or Swift command line tools (for command line version)

## Running the App

### Option 1: Command Line (Quick Test)

```bash
cd ~/Desktop/AppCleaner
swift run
```

This will launch the app from the command line. Note: This creates a basic executable but won't have full GUI capabilities or proper sandboxing.

### Option 2: Build with Xcode (Recommended)

1. **Install Xcode** from the Mac App Store (if not already installed)

2. **Open the project in Xcode:**
   ```bash
   cd ~/Desktop/AppCleaner
   open Package.swift
   ```
   Or simply double-click `Package.swift` in Finder.

3. **Select a target:**
   - In Xcode, select "My Mac" as the run destination

4. **Run the app:**
   - Press Cmd+R or click the Play button
   - The app will build and launch

### Option 3: Create a Standalone .app Bundle

To create a proper macOS app bundle that you can drag to Applications:

1. Open Package.swift in Xcode
2. Go to Product → Archive
3. Once archived, click "Distribute App"
4. Choose "Copy App"
5. Save the .app bundle wherever you like

## Permissions Required

**Important:** For the app to work properly, you need to grant **Full Disk Access**:

1. Open System Settings → Privacy & Security → Full Disk Access
2. Click the + button
3. Navigate to the app and add it
4. Restart the app

Without this permission, the app won't be able to search all system directories for related files.

## Usage

### Analyzing an App

1. **Method 1: Drag & Drop**
   - Drag any .app file from Finder onto the drop zone
   - The app will analyze and show all related files

2. **Method 2: Browse Apps**
   - Click on any app in the sidebar
   - Use the search bar to filter apps

### Deleting Files

1. Select an app to analyze
2. Review the list of related files (all selected by default)
3. Uncheck any files you want to keep
4. Click "Move to Trash"
5. Confirm the deletion

### Smart Monitor (Experimental)

1. Click "Start" in the Smart Monitor section
2. Install a new application
3. The monitor will track which files are created
4. Click "Stop" when done
5. Use the tracked information for future uninstalls

## Project Structure

```
AppCleaner/
├── Package.swift                     # Swift Package configuration
├── Sources/
│   ├── AppCleanerApp.swift          # App entry point
│   ├── ContentView.swift            # Main UI
│   ├── Models/
│   │   ├── AppInfo.swift            # App data model
│   │   └── FileItem.swift           # File item model
│   ├── Views/
│   │   ├── AppListView.swift        # Installed apps list
│   │   ├── FileListView.swift       # Related files display
│   │   └── DropZoneView.swift       # Drag & drop area
│   ├── Services/
│   │   ├── AppScanner.swift         # Find installed apps
│   │   ├── FileDetector.swift       # Locate app-related files
│   │   ├── FileSystemMonitor.swift  # Smart uninstaller monitoring
│   │   └── UninstallService.swift   # Handle deletion
│   └── Utils/
│       └── FileSizeCalculator.swift # Calculate file/folder sizes
└── README.md                        # This file
```

## How It Works

1. **App Scanning**: Searches `/Applications` and `~/Applications` for .app bundles
2. **File Detection**: Uses bundle identifiers and app names to find related files in common macOS locations
3. **Size Calculation**: Recursively calculates directory sizes for accurate reporting
4. **Safe Deletion**: Uses macOS FileManager to move files to Trash (can be recovered)

## Limitations

- **Sandboxing**: If distributed via App Store, some features may be limited due to sandbox restrictions
- **System Apps**: Cannot delete system applications or files in protected locations
- **Smart Monitor**: The file system monitor is experimental and may not catch all file changes
- **Bundle IDs**: Some apps don't use standard bundle identifiers, which may result in missed files

## Building for Distribution

To distribute the app:

1. Open in Xcode
2. Configure code signing with your Apple Developer ID
3. Create an Archive (Product → Archive)
4. Export with Developer ID signing
5. Optionally notarize with Apple for distribution outside the App Store

## Troubleshooting

**App won't launch:**
- Make sure you have macOS 15.0 or later
- Try rebuilding: `swift build --clean`

**Can't see all files:**
- Grant Full Disk Access in System Settings
- Some apps store files in non-standard locations

**Smart Monitor not working:**
- The feature uses FSEvents which may have limitations
- Try stopping and restarting the monitor
- Some installations may not be detected

## License

This project is provided as-is for educational purposes.

## Credits

Built with:
- Swift 6.1.2
- SwiftUI
- Foundation
- AppKit
