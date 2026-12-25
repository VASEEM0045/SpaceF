import QuickLook
import SwiftUI
import UIKit

/// Quick File Preview supporting:
/// - Built-in lightweight Text / Plist (XML & Binary) / JSON viewer with Raw/Pretty toggle
/// - Native iOS `QLPreviewController` (`QuickLook`) for media, PDFs, docs, and everything else
struct FilePreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ThemeManager.self) private var themeManager

    let target: PreviewTarget

    @State private var useQuickLook: Bool
    @State private var textContent: String = ""
    @State private var rawContent: String = ""
    @State private var showPretty = true
    @State private var isTruncated = false
    @State private var loadError: String?
    @State private var didCopy = false

    init(target: PreviewTarget) {
        self.target = target
        _useQuickLook = State(initialValue: !target.prefersTextInspector)
    }

    var body: some View {
        let palette = themeManager.palette

        NavigationStack {
            Group {
                if useQuickLook {
                    QuickLookPreview(url: target.item.url)
                        .ignoresSafeArea(edges: .bottom)
                } else if let loadError {
                    ContentUnavailableView(
                        "Cannot Read File",
                        systemImage: "doc.badge.exclamationmark",
                        description: Text(loadError)
                    )
                } else {
                    ScrollView([.vertical, .horizontal]) {
                        VStack(alignment: .leading, spacing: 8) {
                            if isTruncated {
                                Label("Showing first 512 KB for instant performance.", systemImage: "info.circle")
                                    .font(.caption)
                                    .foregroundStyle(palette.storageTotal)
                            }
                            Text(showPretty ? textContent : rawContent)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(palette.primaryText)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(DesignTokens.spaceM)
                    }
                    .background(palette.background)
                }
            }
            .navigationTitle(target.item.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    if target.prefersTextInspector && !useQuickLook {
                        Button {
                            showPretty.toggle()
                        } label: {
                            Text(showPretty ? "Raw" : "Pretty")
                                .font(.caption.weight(.semibold))
                        }

                        Button {
                            UIPasteboard.general.string = showPretty ? textContent : rawContent
                            didCopy = true
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                        } label: {
                            Image(systemName: didCopy ? "checkmark" : "doc.on.doc")
                        }
                    }

                    Button {
                        useQuickLook.toggle()
                    } label: {
                        Image(systemName: useQuickLook ? "doc.plaintext" : "eye")
                    }
                    .accessibilityLabel(useQuickLook ? "Switch to Text Viewer" : "Switch to QuickLook")
                }
            }
            .task {
                guard !useQuickLook else { return }
                await loadTextFile()
            }
        }
    }

    private func loadTextFile() async {
        let url = target.item.url
        let ext = target.item.fileExtension
        let maxBytes = 512 * 1024

        let result = await Task.detached(priority: .userInitiated) { () -> Result<(String, String, Bool), Error> in
            do {
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let fileSize = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
                let truncated = fileSize > Int64(maxBytes)

                // Attempt binary/XML plist decoding cleanly first.
                if ext == "plist", !truncated {
                    let fullData = try Data(contentsOf: url)
                    if let plistObj = try? PropertyListSerialization.propertyList(from: fullData, format: nil),
                       let xmlData = try? PropertyListSerialization.data(fromPropertyList: plistObj, format: .xml, options: 0),
                       let xmlStr = String(data: xmlData, encoding: .utf8) {
                        let raw = String(data: fullData, encoding: .utf8) ?? xmlStr
                        return .success((xmlStr, raw, false))
                    }
                }

                let data = try handle.read(upToCount: maxBytes) ?? Data()
                let raw = String(data: data, encoding: .utf8)
                    ?? String(data: data, encoding: .isoLatin1)
                    ?? "<Binary content: \(data.count) bytes>"

                var pretty = raw
                if ext == "json", !truncated,
                   let jsonObj = try? JSONSerialization.jsonObject(with: data),
                   let prettyData = try? JSONSerialization.data(withJSONObject: jsonObj, options: [.prettyPrinted, .sortedKeys]),
                   let prettyStr = String(data: prettyData, encoding: .utf8) {
                    pretty = prettyStr
                }
                return .success((pretty, raw, truncated))
            } catch {
                return .failure(error)
            }
        }.value

        switch result {
        case .success(let (pretty, raw, truncated)):
            textContent = pretty
            rawContent = raw
            isTruncated = truncated
        case .failure(let error):
            loadError = error.localizedDescription
        }
    }
}

/// Native `QLPreviewController` wrapper via `QuickLook`.
private struct QuickLookPreview: UIViewControllerRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url)
    }

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: QLPreviewController, context: Context) {
        context.coordinator.url = url
        uiViewController.reloadData()
    }

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        var url: URL

        init(url: URL) {
            self.url = url
        }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as NSURL
        }
    }
}
