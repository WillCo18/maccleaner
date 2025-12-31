import SwiftUI

/// View displaying the list of files related to an app
struct FileListView: View {
    let files: [FileItem]
    @Binding var selectedFiles: Set<FileItem>
    let totalSize: Int64

    var body: some View {
        VStack(spacing: 0) {
            // Header with total size
            HStack {
                Text("\(files.count) items")
                    .font(.headline)
                Spacer()
                Text("Total: \(ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file))")
                    .font(.headline)
                    .foregroundColor(.accentColor)
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // File list
            List(selection: $selectedFiles) {
                ForEach(files) { file in
                    FileRowView(file: file)
                        .tag(file)
                }
            }
            .listStyle(.inset)
        }
    }
}

/// Individual file row
struct FileRowView: View {
    let file: FileItem

    var body: some View {
        HStack {
            Image(systemName: iconName)
                .foregroundColor(iconColor)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(file.path.lastPathComponent)
                    .font(.system(.body, design: .monospaced))

                Text(file.path.path)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(file.formattedSize)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(file.type.rawValue)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(typeColor.opacity(0.2))
                    .foregroundColor(typeColor)
                    .cornerRadius(4)
            }
        }
        .padding(.vertical, 4)
    }

    private var iconName: String {
        switch file.type {
        case .application:
            return "app.fill"
        case .cache:
            return "folder.fill"
        case .preference:
            return "gearshape.fill"
        case .applicationSupport:
            return "folder.fill"
        case .log:
            return "doc.text.fill"
        case .container:
            return "shippingbox.fill"
        case .savedState:
            return "clock.fill"
        case .other:
            return "doc.fill"
        }
    }

    private var iconColor: Color {
        switch file.type {
        case .application:
            return .blue
        case .cache:
            return .orange
        case .preference:
            return .purple
        case .applicationSupport:
            return .green
        case .log:
            return .gray
        case .container:
            return .brown
        case .savedState:
            return .yellow
        case .other:
            return .secondary
        }
    }

    private var typeColor: Color {
        iconColor
    }
}
