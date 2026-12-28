//
//  ListingFilter.swift
//  TakasMobil00
//

import Foundation

struct ListingFilter: Equatable {
    var text = ""
    var category: ListingCategory?
    var city: String?

    /// Aranan her kelime başlıkta veya açıklamada geçmelidir.
    func matches(_ post: PostModel) -> Bool {
        if let category = category, post.listingCategory != category { return false }
        if let city = city, post.geoLocation != city { return false }
        let content = Self.normalize(post.caption + " " + post.description)
        return Self.normalize(text)
            .split(whereSeparator: \.isWhitespace)
            .allSatisfy { content.contains($0) }
    }

    /// Büyük/küçük harf ve Türkçe karakter farkını yok sayar: "ISPARTA", "ısparta" ve "isparta" aynıdır.
    static func normalize(_ text: String) -> String {
        text.lowercased(with: Locale(identifier: "tr_TR"))
            .folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "ı", with: "i")
    }
}
