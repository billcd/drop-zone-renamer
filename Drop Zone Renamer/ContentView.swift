import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var prefix = "IMG_"
    @State private var counterStyle = CounterStyle.threeDigits
    @State private var keepOriginalName = false
    @State private var droppedFiles: [URL] = []
    @State private var previewResults: [RenamePreview] = []
    @State private var showingPreview = false
    @State private var statusMessage = ""
    @State private var isTargeted = false

    var body: some View {
        VStack(spacing: 12) {
            Text("Drop Zone Renamer")
                .font(.headline)
                .padding(.top, 8)

            // Drop Zone
            DropZoneView(droppedFiles: $droppedFiles, isTargeted: $isTargeted)
                .frame(height: 100)

            if !droppedFiles.isEmpty {
                Text("\(droppedFiles.count) file(s) selected")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()

            // Settings
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Prefix:")
                        .frame(width: 80, alignment: .leading)
                    TextField("Prefix", text: $prefix)
                        .textFieldStyle(.roundedBorder)
                }

                HStack {
                    Text("Counter:")
                        .frame(width: 80, alignment: .leading)
                    Picker("", selection: $counterStyle) {
                        ForEach(CounterStyle.allCases, id: \.self) { style in
                            Text(style.displayName).tag(style)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }

                Toggle("Keep original name", isOn: $keepOriginalName)
            }
            .padding(.horizontal)

            Divider()

            // Preview Results
            if showingPreview && !previewResults.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Preview:")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(previewResults) { result in
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(result.originalName)
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(.secondary)
                                    Text("→ \(result.newName)")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(.primary)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                    .frame(maxHeight: 120)
                }
                .padding(.horizontal)
            }

            // Status
            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(statusMessage.contains("Error") ? .red : .green)
                    .padding(.horizontal)
            }

            Spacer()

            // Buttons
            HStack(spacing: 12) {
                Button("Clear") {
                    clearAll()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Preview") {
                    generatePreview()
                }
                .buttonStyle(.bordered)
                .disabled(droppedFiles.isEmpty)

                Button("Apply") {
                    applyRenames()
                }
                .buttonStyle(.borderedProminent)
                .disabled(droppedFiles.isEmpty)
            }
            .padding()
        }
        .frame(width: 320, height: 460)
    }

    private func clearAll() {
        droppedFiles = []
        previewResults = []
        showingPreview = false
        statusMessage = ""
    }

    private func generatePreview() {
        previewResults = FileRenamer.generatePreviews(
            files: droppedFiles,
            prefix: prefix,
            counterStyle: counterStyle,
            keepOriginalName: keepOriginalName
        )
        showingPreview = true
        statusMessage = ""
    }

    private func applyRenames() {
        let previews = FileRenamer.generatePreviews(
            files: droppedFiles,
            prefix: prefix,
            counterStyle: counterStyle,
            keepOriginalName: keepOriginalName
        )

        let result = FileRenamer.applyRenames(previews: previews)

        if result.success {
            statusMessage = "Renamed \(result.count) file(s)"
            droppedFiles = []
            previewResults = []
            showingPreview = false
        } else {
            statusMessage = "Error: \(result.error ?? "Unknown")"
        }
    }
}

struct DropZoneView: View {
    @Binding var droppedFiles: [URL]
    @Binding var isTargeted: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(
                    style: StrokeStyle(lineWidth: 2, dash: [8])
                )
                .foregroundColor(isTargeted ? .accentColor : .gray)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isTargeted ? Color.accentColor.opacity(0.1) : Color.clear)
                )

            VStack(spacing: 8) {
                Image(systemName: "square.and.arrow.down")
                    .font(.system(size: 28))
                    .foregroundColor(isTargeted ? .accentColor : .gray)
                Text("Drop files here")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal)
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers: providers)
            return true
        }
    }

    private func handleDrop(providers: [NSItemProvider]) {
        var urls: [URL] = []
        let group = DispatchGroup()

        for provider in providers {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else { return }

                // Only add files, not directories
                var isDirectory: ObjCBool = false
                if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory),
                   !isDirectory.boolValue {
                    urls.append(url)
                }
            }
        }

        group.notify(queue: .main) {
            droppedFiles = urls.sorted { $0.lastPathComponent < $1.lastPathComponent }
        }
    }
}

enum CounterStyle: String, CaseIterable {
    case threeDigits = "001"
    case fourDigits = "0001"
    case noLeadingZeros = "1"

    var displayName: String { rawValue }

    func format(_ number: Int) -> String {
        switch self {
        case .threeDigits: return String(format: "%03d", number)
        case .fourDigits: return String(format: "%04d", number)
        case .noLeadingZeros: return String(number)
        }
    }
}

struct RenamePreview: Identifiable {
    let id = UUID()
    let originalURL: URL
    let originalName: String
    let newName: String
    let newURL: URL
}

#Preview {
    ContentView()
}
