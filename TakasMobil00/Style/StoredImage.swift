//
//  StoredImage.swift
//  TakasMobil00
//

import SwiftUI

/// Firestore'da saklanan bir fotoğrafı gösterir; yüklenene kadar simge görünür.
struct StoredImage: View {
    let id: String
    var placeholder = "photo"

    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image = image ?? StoredImageCache.cached(id) {
                Image(uiImage: image)
                    .resizable()
            } else {
                Image(systemName: placeholder)
                    .resizable()
            }
        }
        .task(id: id) {
            image = await StoredImageCache.image(id: id)
        }
    }
}

@MainActor
private enum StoredImageCache {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 80 * 1024 * 1024
        return cache
    }()
    /// Aynı fotoğrafı bekleyen satırlar tek indirmeyi paylaşır.
    private static var loading: [String: Task<UIImage?, Never>] = [:]

    static func cached(_ id: String) -> UIImage? {
        cache.object(forKey: id as NSString)
    }

    static func image(id: String) async -> UIImage? {
        if let image = cached(id) { return image }
        if let task = loading[id] { return await task.value }

        let task = Task<UIImage?, Never> {
            let data = await withCheckedContinuation { continuation in
                StorageService.loadImage(id: id) { continuation.resume(returning: $0) }
            }
            // Görsel arka planda çözülür, kaydırma takılmaz.
            return await data.flatMap(UIImage.init(data:))?.byPreparingForDisplay()
        }
        loading[id] = task
        let image = await task.value
        loading[id] = nil
        if let image = image {
            cache.setObject(image, forKey: id as NSString, cost: Int(image.size.width * image.size.height * image.scale * image.scale) * 4)
        }
        return image
    }
}
