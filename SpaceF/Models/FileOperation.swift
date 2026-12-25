import Foundation

/// Pending destination picker intent for batch Copy or Move.
enum TransferOperation: String, Identifiable, Sendable {
    case copy = "Copy"
    case move = "Move"

    var id: String { rawValue }

    var actionVerb: String {
        switch self {
        case .copy: return "Copy Here"
        case .move: return "Move Here"
        }
    }

    var systemImage: String {
        switch self {
        case .copy: return "doc.on.doc"
        case .move: return "folder"
        }
    }
}

/// Centralized modal sheet routes (single source of truth).
enum AnalyzerSheet: Identifiable {
    case itemInfo(StorageItem)
    case transferDestination(TransferOperation, [StorageItem])
    case share([URL])

    var id: String {
        switch self {
        case .itemInfo(let item):
            return "info:\(item.path)"
        case .transferDestination(let op, let items):
            return "transfer:\(op.rawValue):\(items.count)"
        case .share(let urls):
            return "share:\(urls.map(\.path).joined(separator: "|"))"
        }
    }
}

/// Centralized alert models so mutually exclusive warnings never collide.
enum AnalyzerAlert: Identifiable {
    case protectedPath(title: String, message: String)
    case confirmPermanentDelete(items: [StorageItem], totalSize: String)
    case operationResult(title: String, message: String)

    var id: String {
        switch self {
        case .protectedPath(let title, let message):
            return "protected:\(title):\(message)"
        case .confirmPermanentDelete(let items, _):
            return "delete:\(items.count):\(items.first?.path ?? "")"
        case .operationResult(let title, let message):
            return "result:\(title):\(message)"
        }
    }
}

/// Outcome summary of a batch filesystem operation.
struct FileOperationReport: Sendable {
    let succeededCount: Int
    let failedEntries: [(path: String, reason: String)]
    let blockedEntries: [(path: String, reason: String)]
    let freedBytes: Int64
}
