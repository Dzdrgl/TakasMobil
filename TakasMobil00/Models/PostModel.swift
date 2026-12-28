//
//  Post.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/26/23.
//
import Foundation

class PostModel: Encodable, Decodable,Identifiable{
    init(caption: String, likes: [String : Bool], geoLocation: String, description: String,ownerId: String, postId: String, username: String, profile: String, mediaUrl: String, date: Double, likeCount: Int, mediaUrls: [String]? = nil, category: ListingCategory? = nil, wantedCategories: [ListingCategory] = []) {
        self.caption = caption
        self.likes = likes
        self.geoLocation = geoLocation
        self.description = description
        self.ownerId = ownerId
        self.postId = postId
        self.username = username
        self.profile = profile
        self.mediaUrl = mediaUrl
        self.date = date
        self.likeCount = likeCount
        self.mediaUrls = mediaUrls
        self.category = category?.rawValue
        self.wantedCategories = wantedCategories.map(\.rawValue)
    }
    
    var id: String { postId }
    var caption: String
    var likes : [String : Bool]
    var geoLocation: String
    var description: String
    var ownerId: String
    var postId: String
    var username: String
    var profile: String
    var mediaUrl: String
    var date: Double
    var likeCount: Int
    // Eski ilanlarda bu alanlar yok, bu yüzden opsiyonel.
    var mediaUrls: [String]?
    var isTraded: Bool?
    var category: String?
    var wantedCategories: [String]?
    
}

extension PostModel {
    /// İlk fotoğraf kapaktır.
    var photoIds: [String] {
        mediaUrls ?? (mediaUrl.isEmpty ? [] : [mediaUrl])
    }

    var listingCategory: ListingCategory? {
        category.flatMap(ListingCategory.init(rawValue:))
    }

    /// İlan sahibinin karşılığında istediği kategoriler. Boşsa tercih belirtmemiştir.
    var wantedListingCategories: [ListingCategory] {
        (wantedCategories ?? []).compactMap(ListingCategory.init(rawValue:))
    }

    var tradeListing: TradeListing {
        TradeListing(postId: postId, ownerId: ownerId, username: username, caption: caption, mediaUrl: mediaUrl)
    }
}
