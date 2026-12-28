//
//  ImageCompression.swift
//  TakasMobil00
//

import UIKit

extension UIImage {
    /// Firestore belgeleri en fazla 1 MB olabilir. Fotoğrafı küçültüp bu sınırın çok altında tutar.
    func compressedForUpload(maxSide: CGFloat, maxBytes: Int = 300_000) -> Data? {
        let scale = Swift.min(1, maxSide / Swift.max(size.width, size.height))
        let size = CGSize(width: self.size.width * scale, height: self.size.height * scale)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            self.draw(in: CGRect(origin: .zero, size: size))
        }

        for quality in [0.7, 0.5, 0.3, 0.1] {
            if let data = resized.jpegData(compressionQuality: quality), data.count <= maxBytes {
                return data
            }
        }
        return nil
    }
}
