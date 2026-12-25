import AVFoundation
import Foundation
import ImageIO
import UIKit

/// Async memory-cached thumbnail generator using `ImageIO` downsampling for images/PDFs
/// and `AVAssetImageGenerator` for videos. Keeps main-thread decoding at zero.
actor ThumbnailCache {
    static let shared = ThumbnailCache()

    private let cache = NSCache<NSString, UIImage>()
    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    init() {
        cache.countLimit = 240
        cache.totalCostLimit = 32 * 1024 * 1024
    }

    func thumbnail(for item: StorageItem, maxPixelSize: Int = 96) async -> UIImage? {
        let key = "\(item.path)#\(maxPixelSize)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        if let existingTask = inFlight[key as String] {
            return await existingTask.value
        }

        let ext = item.fileExtension
        let path = item.path
        let task = Task.detached(priority: .utility) { () -> UIImage? in
            if ["mp4", "mov", "m4v", "mkv", "avi", "webm"].contains(ext) {
                return Self.generateVideoThumbnail(path: path, maxPixelSize: maxPixelSize)
            }
            return Self.generateImageThumbnail(path: path, maxPixelSize: maxPixelSize)
        }

        inFlight[key as String] = task
        let image = await task.value
        inFlight.removeValue(forKey: key as String)

        if let image {
            let cost = Int(image.size.width * image.size.height * 4)
            cache.setObject(image, forKey: key, cost: cost)
        }
        return image
    }

    private static func generateImageThumbnail(path: String, maxPixelSize: Int) -> UIImage? {
        let url = URL(fileURLWithPath: path)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    private static func generateVideoThumbnail(path: String, maxPixelSize: Int) -> UIImage? {
        let url = URL(fileURLWithPath: path)
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: maxPixelSize, height: maxPixelSize)
        let time = CMTime(seconds: 0.5, preferredTimescale: 600)
        guard let cgImage = try? generator.copyCGImage(at: time, actualTime: nil) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
