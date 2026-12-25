import SwiftUI

/// Lightweight folder browser sheet used to choose a destination for Copy / Move operations.
struct DestinationPickerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let operation: TransferOperation
    let items: [StorageItem]
    let startPath: String
    let listSubdirectories: (String) async throws -> [String]
    let onConfirm: (String) -> Void

    @State private var currentPath: String
    @State private var subdirectories: [String] = []
    @State private var isLoading = false
    @State private var errorText: String?

    init(
        operation: TransferOperation,
        items: [StorageItem],
        startPath: String,
        listSubdirectories: @escaping (String) async throws -> [String],
        onConfirm: @escaping (String) -> Void
    ) {
        self.operation = operation
        self.items = items
        self.startPath = startPath
        self.listSubdirectories = listSubdirectories
        self.onConfirm = onConfirm
        _currentPath = State(initialValue: startPath)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                BreadcrumbBar(
                    segments: PathSafety.breadcrumbs(for: currentPath),
                    onSelectSegment: { currentPath = $0 }
                )

                List {
                    if let errorText {
                        Text(errorText)
                            .font(.footnote)
                            .foregroundStyle(DesignTokens.destructive)
                    } else if isLoading {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                    } else if subdirectories.isEmpty {
                        Text("No subfolders in this directory.")
                            .font(.subheadline)
                            .foregroundStyle(DesignTokens.textSecondary)
                    } else {
                        ForEach(subdirectories, id: \.self) { folderPath in
                            Button {
                                currentPath = folderPath
                            } label: {
                                HStack(spacing: DesignTokens.spaceSM) {
                                    Image(systemName: "folder.fill")
                                        .foregroundStyle(DesignTokens.folderTint)
                                    Text(PathSafety.displayTitle(for: folderPath))
                                        .foregroundStyle(DesignTokens.textPrimary)
                                        .lineLimit(1)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(DesignTokens.textTertiary)
                                }
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("\(operation.rawValue) \(items.count) item\(items.count == 1 ? "" : "s")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(operation.actionVerb) {
                        onConfirm(currentPath)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .task(id: currentPath) {
                await loadSubdirectories(for: currentPath)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func loadSubdirectories(for path: String) async {
        isLoading = true
        errorText = nil
        do {
            let dirs = try await listSubdirectories(path)
            guard !Task.isCancelled else { return }
            subdirectories = dirs
        } catch {
            guard !Task.isCancelled else { return }
            subdirectories = []
            errorText = error.localizedDescription
        }
        isLoading = false
    }
}
