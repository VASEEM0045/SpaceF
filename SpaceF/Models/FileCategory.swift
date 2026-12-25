import SwiftUI

/// High-level storage breakdown buckets displayed on the Bento Dashboard.
enum DashboardCategory: String, CaseIterable, Identifiable, Sendable {
    case videos = "Videos"
    case photos = "Photos"
    case audio = "Audio"
    case archives = "Archives"
    case apps = "Apps"
    case documents = "Documents"
    case other = "Other"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .videos: return "play.rectangle.fill"
        case .photos: return "photo.on.rectangle.angled"
        case .audio: return "waveform"
        case .archives: return "doc.zipper"
        case .apps: return "square.stack.3d.up.fill"
        case .documents: return "doc.text.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .videos: return Color(hex: 0x6366F1)
        case .photos: return Color(hex: 0x06B6D4)
        case .audio: return Color(hex: 0xEC4899)
        case .archives: return Color(hex: 0xF59E0B)
        case .apps: return Color(hex: 0x3B82F6)
        case .documents: return Color(hex: 0x10B981)
        case .other: return Color(hex: 0x64748B)
        }
    }

    static func classify(path: String, name: String) -> DashboardCategory {
        // Items inside app bundle / data containers count as Apps/Containers only when inside container roots
        // and not user media files directly inside Media/DCIM.
        let lowerPath = path.lowercased()
        let ext = (name as NSString).pathExtension.lowercased()

        switch ext {
        case "mp4", "mkv", "mov", "m4v", "avi", "webm", "flv", "3gp":
            return .videos
        case "jpg", "jpeg", "png", "heic", "heif", "gif", "webp", "bmp", "tiff", "dng", "raw", "svg":
            return .photos
        case "mp3", "m4a", "flac", "wav", "aac", "ogg", "caf", "aiff", "opus":
            return .audio
        case "zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz", "ipsw", "xip":
            return .archives
        case "ipa", "tipa", "deb", "app", "dylib", "dmg", "nsp", "xci":
            return .apps
        case "pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "md", "rtf", "csv", "epub", "pages", "numbers", "key":
            return .documents
        default:
            if lowerPath.contains("/containers/bundle/application/") ||
                lowerPath.contains("/containers/data/application/") {
                return .apps
            }
            return .other
        }
    }
}

/// Summary card metrics + top largest files belonging to one dashboard category.
struct CategorySummary: Identifiable, Sendable {
    let category: DashboardCategory
    let totalBytes: Int64
    let fileCount: Int
    let topFiles: [StorageItem]

    var id: DashboardCategory { category }
    var formattedSize: String { SpaceFormatting.byteCount(totalBytes) }
}
