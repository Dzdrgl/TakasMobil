//
//  PostService.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/26/23.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

class PostService{
    
    static var posts = AuthService.storeRoot.collection("posts")
    static var allPosts = AuthService.storeRoot.collection("allPosts")
    static var timeline = AuthService.storeRoot.collection("timeline")

    static func PostsUserId(userId: String) -> DocumentReference {
        return posts.document(userId)
    }
    static var AllPosts: CollectionReference {
            return allPosts
        }
    static func TimelineUserId(userId: String) -> DocumentReference {
        return timeline.document(userId)
    }

    /// Kullanıcının ilanları en son ne zaman değiştirdiği; listeler buna göre yenilenir.
    static var lastChange = Date.distantPast

    static func userPosts(userId: String) async throws -> [PostModel] {
        decode(try await PostsUserId(userId: userId).collection("posts").getDocuments())
    }

    static func feedPage(after cursor: DocumentSnapshot?, size: Int = 20) async throws -> (posts: [PostModel], cursor: DocumentSnapshot?, hasMore: Bool) {
        var query = allPosts.order(by: "date", descending: true).limit(to: size)
        if let cursor = cursor {
            query = query.start(afterDocument: cursor)
        }
        let snapshot = try await query.getDocuments()
        return (decode(snapshot), snapshot.documents.last, snapshot.documents.count == size)
    }

    static func likedPosts(userId: String) async throws -> [PostModel] {
        decode(try await allPosts.whereField("likes.\(userId)", isEqualTo: true).getDocuments())
    }

    static func posts(in categories: [ListingCategory]) async throws -> [PostModel] {
        guard !categories.isEmpty else { return [] }
        return decode(try await allPosts.whereField("category", in: categories.map(\.rawValue)).getDocuments())
    }

    static func everyPost() async throws -> [PostModel] {
        decode(try await allPosts.getDocuments())
    }

    private static func decode(_ snapshot: QuerySnapshot) -> [PostModel] {
        snapshot.documents.compactMap { try? PostModel(fromDictionary: $0.data()) }
    }

    /// İlanın uygulamada okunan iki kopyası.
    static func postReferences(ownerId: String, postId: String) -> [DocumentReference] {
        [PostsUserId(userId: ownerId).collection("posts").document(postId), AllPosts.document(postId)]
    }

    static func updateLike(post: PostModel, userId: String, liked: Bool, onCompletion: @escaping (Error?) -> Void) {
        let changes: [String: Any] = [
            "likes.\(userId)": liked,
            "likeCount": FieldValue.increment(Int64(liked ? 1 : -1))
        ]
        let batch = AuthService.storeRoot.batch()
        for ref in postReferences(ownerId: post.ownerId, postId: post.postId) {
            batch.updateData(changes, forDocument: ref)
        }
        batch.commit(completion: onCompletion)
        TimelineUserId(userId: post.ownerId).collection("timeline").document(post.postId).updateData(changes)
    }

    static func deletePost(post: PostModel, onSuccess: @escaping () -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        let batch = AuthService.storeRoot.batch()
        for ref in postReferences(ownerId: post.ownerId, postId: post.postId) {
            batch.deleteDocument(ref)
        }
        batch.deleteDocument(TimelineUserId(userId: post.ownerId).collection("timeline").document(post.postId))
        for id in post.photoIds where !id.contains("/") {
            batch.deleteDocument(StorageService.images.document(id))
        }
        batch.commit { error in
            if let error = error {
                onError(error.localizedDescription)
                return
            }
            lastChange = Date()
            onSuccess()
        }
    }
}
