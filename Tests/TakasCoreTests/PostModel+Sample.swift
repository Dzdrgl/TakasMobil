@testable import TakasCore

extension PostModel {
    static func sample(id: String, owner: String = "ali", city: String = "Sakarya", date: Double = 0, category: ListingCategory? = nil, wants: [ListingCategory] = []) -> PostModel {
        PostModel(caption: id, likes: [:], geoLocation: city, description: "", ownerId: owner, postId: id, username: owner, profile: "", mediaUrl: "", date: date, likeCount: 0, category: category, wantedCategories: wants)
    }
}
