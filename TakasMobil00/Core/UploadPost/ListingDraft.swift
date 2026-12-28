//
//  ListingDraft.swift
//  TakasMobil00
//

import SwiftUI

struct ListingPhoto: Identifiable {
    enum Source {
        case stored(String)
        case picked(PickedPhoto)
    }

    let id: String
    let source: Source

    init(stored imageId: String) {
        id = imageId
        source = .stored(imageId)
    }

    init(picked photo: PickedPhoto) {
        id = UUID().uuidString
        source = .picked(photo)
    }
}

/// Yeni ilan ve düzenleme ekranlarının ortak form verisi.
struct ListingDraft {
    static let maxPhotos = 5
    static let maxCaption = 60

    var photos: [ListingPhoto] = []
    var caption = ""
    var description = ""
    var category: ListingCategory?
    var wantedCategories: Set<ListingCategory> = []

    init() { }

    init(post: PostModel) {
        photos = post.photoIds.map(ListingPhoto.init(stored:))
        caption = post.caption
        description = post.description
        category = post.listingCategory
        wantedCategories = Set(post.wantedListingCategories)
    }

    var trimmedCaption: String { caption.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedDescription: String { description.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Seçilenler, formdaki sırayla.
    var sortedWantedCategories: [ListingCategory] {
        ListingCategory.allCases.filter(wantedCategories.contains)
    }

    /// Yayınlamadan önce doldurulması gereken alanlar.
    var missingFields: [String] {
        var missing: [String] = []
        if photos.isEmpty { missing.append("fotoğraf") }
        if trimmedCaption.isEmpty { missing.append("başlık") }
        if category == nil { missing.append("kategori") }
        return missing
    }

    var pickedData: [Data] {
        photos.compactMap { photo in
            if case .picked(let picked) = photo.source { return picked.data }
            return nil
        }
    }

    var photoSources: [ListingPhotoSource] {
        photos.map { photo in
            switch photo.source {
            case .stored(let id): return .stored(id)
            case .picked(let picked): return .new(picked.data)
            }
        }
    }
}
