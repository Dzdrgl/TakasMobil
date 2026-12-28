//
//  ListingMatcher.swift
//  TakasMobil00
//

import Foundation

struct MatchSuggestion: Identifiable {
    let mine: PostModel
    let theirs: PostModel
    /// İki taraf da diğerinin kategorisini istiyor.
    let isMutual: Bool
    let isSameCity: Bool

    var id: String { theirs.postId }

    /// Karşılıklı istek, şehir yakınlığından her zaman daha değerlidir.
    var score: Int { (isMutual ? 2 : 0) + (isSameCity ? 1 : 0) }
}

/// Kullanıcının ilanları için takas edilebilecek ilanları önerir.
enum ListingMatcher {
    /// Takas edilmemiş ilanların karşılığında istenen kategoriler; yalnızca bunlar indirilir.
    static func wantedCategories(in mine: [PostModel]) -> [ListingCategory] {
        let wanted = Set(mine.filter { $0.isTraded != true }.flatMap(\.wantedListingCategories))
        return ListingCategory.allCases.filter(wanted.contains)
    }

    /// Her ilan en fazla bir kez, kullanıcının ona en uygun ilanıyla önerilir.
    static func suggestions(for userId: String, in posts: [PostModel]) -> [MatchSuggestion] {
        let available = posts.filter { $0.isTraded != true }
        let mine = available.filter { $0.ownerId == userId }

        return available
            .filter { $0.ownerId != userId }
            .compactMap { theirs in
                mine.compactMap { match($0, with: theirs) }.max { $0.score < $1.score }
            }
            .sorted { ($0.score, $0.theirs.date) > ($1.score, $1.theirs.date) }
    }

    static func match(_ mine: PostModel, with theirs: PostModel) -> MatchSuggestion? {
        guard let myCategory = mine.listingCategory,
              let theirCategory = theirs.listingCategory,
              mine.wantedListingCategories.contains(theirCategory) else { return nil }

        // Karşı taraf tercih belirtmediyse her teklife açık sayılır.
        let theirWishes = theirs.wantedListingCategories
        let isMutual = theirWishes.contains(myCategory)
        guard isMutual || theirWishes.isEmpty else { return nil }

        return MatchSuggestion(
            mine: mine,
            theirs: theirs,
            isMutual: isMutual,
            isSameCity: !mine.geoLocation.isEmpty && mine.geoLocation == theirs.geoLocation
        )
    }
}
