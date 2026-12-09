import SwiftUI
import UniformTypeIdentifiers

struct TodoloBackupFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct SettingsView: View {
    @EnvironmentObject private var viewModel: TodoloViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var exportDocument: TodoloBackupFile?
    @State private var statusBanner: String?

    private let resolution = SharedStore.shared.resolution

    var body: some View {
        NavigationStack {
            Form {
                Section("How to Add Widgets") {
                    VStack(alignment: .leading, spacing: 8) {
                        stepRow("1", "Long-press your iPhone Home Screen until icons jiggle, then tap + (Edit → Add Widget).")
                        stepRow("2", "Search for Todolo and pick Small, Medium, or Large.")
                        stepRow("3", "Long-press the placed widget → Edit Widget → choose any of your lists.")
                        stepRow("4", "Tap checkboxes directly on your Home Screen to check off tasks in place.")
                    }
                    .padding(.vertical, 4)
                }

                Section("Widget Sync Status") {
                    LabeledContent("Shared Container") {
                        Label(
                            resolution.isSharedContainer ? "Connected" : "Local Fallback",
                            systemImage: resolution.isSharedContainer ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
                        )
                        .foregroundStyle(resolution.isSharedContainer ? .green : .orange)
                        .font(.subheadline.weight(.semibold))
                    }

                    LabeledContent("Resolved Via", value: resolution.source)

                    if let groupID = resolution.groupID {
                        LabeledContent("App Group") {
                            Text(groupID)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button {
                        viewModel.forceRefreshWidgets()
                        statusBanner = "Reloaded all Home Screen widgets."
                    } label: {
                        Label("Force Refresh All Widgets", systemImage: "arrow.clockwise")
                    }
                }

                Section("Backup & Restore") {
                    Button {
                        if let data = SharedStore.shared.exportJSONData() {
                            exportDocument = TodoloBackupFile(data: data)
                            showingExporter = true
                        }
                    } label: {
                        Label("Export Lists & Themes (JSON)", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showingImporter = true
                    } label: {
                        Label("Import Backup (JSON)", systemImage: "square.and.arrow.down")
                    }

                    if let statusBanner {
                        Text(statusBanner)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("About Todolo") {
                    LabeledContent("Version", value: "1.0.0")
                    Text("100% free, offline, and paywall-free. All tasks and widget themes stay on your device.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .fileExporter(
                isPresented: $showingExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: "todolo-backup"
            ) { result in
                switch result {
                case .success:
                    statusBanner = "Backup exported successfully."
                case .failure(let error):
                    statusBanner = "Export failed: \(error.localizedDescription)"
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                    do {
                        let data = try Data(contentsOf: url)
                        try viewModel.importBackup(data: data)
                        statusBanner = "Backup restored (\(viewModel.lists.count) lists)."
                    } catch {
                        statusBanner = "Import failed: \(error.localizedDescription)"
                    }
                case .failure(let error):
                    statusBanner = "Import canceled: \(error.localizedDescription)"
                }
            }
        }
    }

    private func stepRow(_ num: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(num)
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color.accentColor, in: Circle())
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }
}
