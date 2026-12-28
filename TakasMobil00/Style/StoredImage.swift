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
            if let image = image {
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
    private static let cache = NSCache<NSString, UIImage>()

    static func image(id: String) async -> UIImage? {
        if let cached = cache.object(forKey: id as NSString) {
            return cached
        }
        let data = await withCheckedContinuation { continuation in
            StorageService.loadImage(id: id) { continuation.resume(returning: $0) }
        }
        guard let image = data.flatMap(UIImage.init(data:)) else { return nil }
        cache.setObject(image, forKey: id as NSString)
        return image
    }
}
