import Darwin
import Foundation

/// Thread-safe cached formatters kept outside SwiftUI view bodies to avoid
/// per-row allocation during scrolling.
enum SpaceFormatting {
    static func byteCount(_ bytes: Int64) -> String {
        if bytes <= 0 {
            return "0 B"
        }
        let value = Double(bytes)
        let kib = 1024.0
        let mib = kib * 1024.0
        let gib = mib * 1024.0
        let tib = gib * 1024.0

        if value >= tib {
            return String(format: "%.2f TB", value / tib)
        } else if value >= gib {
            return String(format: "%.2f GB", value / gib)
        } else if value >= mib {
            return String(format: "%.2f MB", value / mib)
        } else if value >= kib {
            return String(format: "%.1f KB", value / kib)
        } else {
            return "\(bytes) B"
        }
    }

    static func percentage(_ ratio: Double) -> String {
        let clamped = max(0, min(100, ratio))
        return String(format: "%.2f%%", clamped)
    }

    static func storageCount(files: Int, folders: Int) -> String {
        "\(files) / \(folders)"
    }

    static func exactBytes(_ bytes: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let formatted = formatter.string(from: NSNumber(value: bytes)) ?? "\(bytes)"
        return "\(formatted) bytes"
    }

    static func date(_ date: Date?) -> String {
        guard let date else { return "Unknown" }
        return Date.FormatStyle(date: .abbreviated, time: .shortened).format(date)
    }

    static func octalPermissions(_ mode: UInt16) -> String {
        let permBits = mode & 0o7777
        return String(format: "%04o", permBits)
    }

    static func symbolicPermissions(_ mode: UInt16) -> String {
        let fileType: Character
        switch mode & S_IFMT {
        case S_IFDIR: fileType = "d"
        case S_IFLNK: fileType = "l"
        case S_IFCHR: fileType = "c"
        case S_IFBLK: fileType = "b"
        case S_IFIFO: fileType = "p"
        case S_IFSOCK: fileType = "s"
        default: fileType = "-"
        }

        let flags: [(UInt16, Character)] = [
            (0o400, "r"), (0o200, "w"), (0o100, "x"),
            (0o040, "r"), (0o020, "w"), (0o010, "x"),
            (0o004, "r"), (0o002, "w"), (0o001, "x")
        ]

        var result = String(fileType)
        for (mask, char) in flags {
            result.append((mode & mask) != 0 ? char : "-")
        }
        return result
    }
}
