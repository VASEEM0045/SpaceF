import SwiftUI

/// Descriptor returned by `SmartIconProvider` for rendering layered SF Symbol icons,
/// context badges, color-coding, and compact extension pills.
struct SmartIconSpec: Equatable, Sendable {
    let symbolName: String
    let foreground: Color
    let background: Color
    let badgeSymbol: String?
    let badgeColor: Color?
    let extensionPill: String?
    let isDimmed: Bool
    let supportsThumbnail: Bool
}

/// Dynamic smart icon engine for folders, file formats, game ROMs/binaries, and hidden items.
enum SmartIconProvider {
    static func spec(for item: StorageItem, theme: AppThemePalette) -> SmartIconSpec {
        let lowerName = item.name.lowercased()
        let ext = item.fileExtension

        if item.isSymlink && !item.isDirectory {
            return SmartIconSpec(
                symbolName: "link",
                foreground: Color(hex: 0xA855F7),
                background: Color(hex: 0xA855F7).opacity(0.16),
                badgeSymbol: item.isProtected ? "lock.fill" : "arrow.turn.up.right",
                badgeColor: item.isProtected ? .orange : Color(hex: 0xA855F7),
                extensionPill: nil,
                isDimmed: false,
                supportsThumbnail: false
            )
        }

        if item.isDirectory {
            return folderSpec(name: lowerName, originalName: item.name, isProtected: item.isProtected, theme: theme)
        }

        return fileSpec(ext: ext, isProtected: item.isProtected, isHidden: item.name.hasPrefix("."))
    }

    // MARK: - Smart Folders

    private static func folderSpec(
        name: String,
        originalName: String,
        isProtected: Bool,
        theme: AppThemePalette
    ) -> SmartIconSpec {
        let baseBlue = theme.id == .classicESBlue ? Color(hex: 0x42A5F5) : theme.accent
        let hidden = originalName.hasPrefix(".")

        let (badge, badgeColor, tint): (String?, Color?, Color) = {
            if name == "dcim" {
                return ("camera.fill", Color(hex: 0x06B6D4), Color(hex: 0x06B6D4))
            } else if name == "download" || name == "downloads" {
                return ("arrow.down", Color(hex: 0x3B82F6), Color(hex: 0x3B82F6))
            } else if name == "movies" || name == "videos" || name == "video" {
                return ("play.fill", Color(hex: 0x6366F1), Color(hex: 0x6366F1))
            } else if name == "pictures" || name == "photos" || name == "photodata" || name == "images" {
                return ("photo.fill", Color(hex: 0x0EA5E9), Color(hex: 0x0EA5E9))
            } else if name == "music" || name == "audio" || name == "recordings" {
                return ("waveform", Color(hex: 0xEC4899), Color(hex: 0xEC4899))
            } else if name == "caches" || name == "cache" || name == "tmp" || name == "temp" {
                return ("sparkles", Color(hex: 0xF59E0B), Color(hex: 0xF59E0B))
            } else if name == "application" || name == "applications" || name == "containers" {
                return ("square.grid.2x2.fill", Color(hex: 0x8B5CF6), Color(hex: 0x8B5CF6))
            } else if hidden {
                return ("eye.slash.fill", Color(.systemGray), Color(.systemGray))
            } else {
                return (nil, nil, baseBlue)
            }
        }()

        return SmartIconSpec(
            symbolName: "folder.fill",
            foreground: hidden ? tint.opacity(0.68) : tint,
            background: tint.opacity(hidden ? 0.11 : 0.16),
            badgeSymbol: isProtected ? "lock.fill" : badge,
            badgeColor: isProtected ? Color(hex: 0xF59E0B) : badgeColor,
            extensionPill: nil,
            isDimmed: hidden,
            supportsThumbnail: false
        )
    }

    // MARK: - Smart File Formats

    private static func fileSpec(ext: String, isProtected: Bool, isHidden: Bool) -> SmartIconSpec {
        let pill = ext.isEmpty ? nil : String(ext.uppercased().prefix(4))

        switch ext {
        // Archives & Installers
        case "zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz", "ipsw", "xip":
            return SmartIconSpec(
                symbolName: "doc.zipper",
                foreground: Color(hex: 0xF59E0B),
                background: Color(hex: 0xF59E0B).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )
        case "ipa", "tipa", "deb":
            return SmartIconSpec(
                symbolName: "shippingbox.fill",
                foreground: Color(hex: 0x3B82F6),
                background: Color(hex: 0x3B82F6).opacity(0.18),
                badgeSymbol: isProtected ? "lock.fill" : "arrow.down.app.fill",
                badgeColor: isProtected ? .orange : Color(hex: 0x2563EB),
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )

        // Video
        case "mp4", "mkv", "mov", "m4v", "avi", "webm", "flv":
            return SmartIconSpec(
                symbolName: "play.rectangle.fill",
                foreground: Color(hex: 0x6366F1),
                background: Color(hex: 0x6366F1).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: true
            )

        // Audio
        case "mp3", "flac", "wav", "m4a", "aac", "ogg", "caf", "aiff":
            return SmartIconSpec(
                symbolName: "waveform",
                foreground: Color(hex: 0xEC4899),
                background: Color(hex: 0xEC4899).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )

        // Images
        case "jpg", "jpeg", "png", "heic", "heif", "webp", "gif", "bmp", "tiff", "dng", "raw":
            return SmartIconSpec(
                symbolName: "photo.fill",
                foreground: Color(hex: 0x06B6D4),
                background: Color(hex: 0x06B6D4).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: true
            )

        // Code, Config & Databases
        case "plist", "json", "xml", "yml", "yaml":
            return SmartIconSpec(
                symbolName: "curlybraces",
                foreground: Color(hex: 0x10B981),
                background: Color(hex: 0x10B981).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )
        case "swift", "py", "sh", "js", "ts", "c", "cpp", "m", "h":
            return SmartIconSpec(
                symbolName: "chevron.left.forwardslash.chevron.right",
                foreground: Color(hex: 0x22C55E),
                background: Color(hex: 0x22C55E).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )
        case "db", "sqlite", "sqlite3":
            return SmartIconSpec(
                symbolName: "cylinder.split.1x2.fill",
                foreground: Color(hex: 0x14B8A6),
                background: Color(hex: 0x14B8A6).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )
        case "log":
            return SmartIconSpec(
                symbolName: "text.alignleft",
                foreground: Color(hex: 0x64748B),
                background: Color(hex: 0x64748B).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: "LOG",
                isDimmed: isHidden,
                supportsThumbnail: false
            )

        // Documents
        case "pdf":
            return SmartIconSpec(
                symbolName: "doc.richtext.fill",
                foreground: Color(hex: 0xEF4444),
                background: Color(hex: 0xEF4444).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: "PDF",
                isDimmed: isHidden,
                supportsThumbnail: true
            )
        case "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "md", "rtf", "csv", "epub":
            return SmartIconSpec(
                symbolName: "doc.text.fill",
                foreground: Color(hex: 0x0EA5E9),
                background: Color(hex: 0x0EA5E9).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )

        // Game ROMs & Binaries
        case "nsp", "xci", "iso", "bin", "dmg":
            return SmartIconSpec(
                symbolName: "gamecontroller.fill",
                foreground: Color(hex: 0xF97316),
                background: Color(hex: 0xF97316).opacity(0.18),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )
        case "dylib":
            return SmartIconSpec(
                symbolName: "cpu.fill",
                foreground: Color(hex: 0xA855F7),
                background: Color(hex: 0xA855F7).opacity(0.18),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: "DYLIB",
                isDimmed: isHidden,
                supportsThumbnail: false
            )

        default:
            return SmartIconSpec(
                symbolName: "doc.fill",
                foreground: Color(.secondaryLabel),
                background: Color(.systemGray).opacity(0.16),
                badgeSymbol: isProtected ? "lock.fill" : nil,
                badgeColor: isProtected ? .orange : nil,
                extensionPill: pill,
                isDimmed: isHidden,
                supportsThumbnail: false
            )
        }
    }
}
