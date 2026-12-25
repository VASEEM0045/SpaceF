import SwiftUI
import UIKit

/// Detailed inspector sheet showing resolved app metadata, exact POSIX metadata,
/// allocated vs logical size, protection state, Quick Preview, and one-tap path copy.
struct ItemInfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router

    let item: StorageItem

    @State private var didCopyPath = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: DesignTokens.spaceSM) {
                        ItemIconView(item: item, showThumbnails: true, size: 46)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.displayName)
                                .font(.headline)
                                .foregroundStyle(DesignTokens.textPrimary)
                            if let subtitle = item.subtitle {
                                Text(subtitle)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(DesignTokens.textSecondary)
                            } else {
                                Text(item.isDirectory ? "Directory" : (item.isSymlink ? "Symbolic Link" : "File"))
                                    .font(.subheadline)
                                    .foregroundStyle(DesignTokens.textSecondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)

                    if !item.isDirectory {
                        Button {
                            dismiss()
                            router.preview(item)
                        } label: {
                            Label("Quick Preview File", systemImage: "eye.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }

                if item.isProtected {
                    Section {
                        Label(
                            "Protected system path. Permanent deletion and moving are blocked for safety.",
                            systemImage: "lock.shield.fill"
                        )
                        .font(.footnote)
                        .foregroundStyle(Color(.systemOrange))
                    }
                }

                Section("Storage") {
                    detailRow("Allocated Size", value: item.formattedSize)
                    detailRow("Exact Disk Bytes", value: SpaceFormatting.exactBytes(item.sizeBytes))
                    detailRow("Logical Size", value: SpaceFormatting.byteCount(item.logicalBytes))
                    detailRow("Storage Share", value: item.formattedPercentage)
                    detailRow("Files / Folders", value: item.formattedCounts)
                }

                Section("Path") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.path)
                            .font(.footnote.monospaced())
                            .foregroundStyle(DesignTokens.textPrimary)
                            .textSelection(.enabled)

                        Button {
                            UIPasteboard.general.string = item.path
                            didCopyPath = true
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                        } label: {
                            Label(
                                didCopyPath ? "Path Copied" : "Copy Full Path",
                                systemImage: didCopyPath ? "checkmark" : "doc.on.doc"
                            )
                            .font(.subheadline.weight(.medium))
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("POSIX Metadata") {
                    detailRow("Permissions", value: "\(SpaceFormatting.symbolicPermissions(item.permissions)) (\(SpaceFormatting.octalPermissions(item.permissions)))")
                    detailRow("Owner UID : GID", value: "\(item.ownerUID) : \(item.groupGID)")
                    detailRow("Inode", value: "\(item.inode)")
                    detailRow("Modified", value: SpaceFormatting.date(item.modificationDate))
                }
            }
            .navigationTitle("Info & Path")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func detailRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(DesignTokens.textSecondary)
            Spacer()
            Text(value)
                .font(.footnote.monospacedDigit())
                .foregroundStyle(DesignTokens.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }
}
