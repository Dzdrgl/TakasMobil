//
//  ImageCompression.swift
//  TakasMobil00
//

import UIKit

extension Data {
    /// Firestore belgeleri en fazla 1 MB olabilir. Fotoğrafı küçültüp bu sınırın çok altında tutar.
    func compressedForUpload(maxSide: CGFloat = 800, maxBytes: Int = 300_000) -> Data? {
        guard let image = UIImage(data: self) else { return nil }
        let scale = Swift.min(1, maxSide / Swift.max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }

        for quality in [0.7, 0.5, 0.3, 0.1] {
            if let data = resized.jpegData(compressionQuality: quality), data.count <= maxBytes {
                return data
            }
        }
        return nil
    }
}
