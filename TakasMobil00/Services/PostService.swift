//
//  PostService.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/26/23.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage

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

    static func uploadPost(caption: String, geoLocation:String, description:String, category: ListingCategory, wantedCategories: [ListingCategory], imageData: Data, onSuccess: @escaping()-> Void, onError: @escaping(_ errorMessage: String) -> Void){
        guard let userId = Auth.auth ().currentUser?.uid else {return}

        let postId = PostService.PostsUserId(userId: userId).collection("posts").document().documentID

        let storagePostRef = StorageService.storagePostId(postId: postId)
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpg"
        // Storage kuralları fotoğrafın sahibini buradan bilir.
        metadata.customMetadata = ["ownerId": userId]

        StorageService.savePostImage(userId: userId,geoLocation: geoLocation,description:description, category: category, wantedCategories: wantedCategories, caption: caption, postId: postId, imageData: imageData, metadata: metadata, storagePostRef: storagePostRef, onSuccess: onSuccess , onError: onError)
    }

    static func loadPost(postId: String, onSuccess: @escaping(_ post: PostModel)-> Void) {
        PostService.allPosts.document(postId).getDocument { (snapshot, err) in
            guard let snap = snapshot else {
                print("Error")
                return
            }
            let dict = snap.data()
            guard let decoded = try? PostModel.init (fromDictionary: dict!)
            else{
                return
            }
            onSuccess(decoded)
        }
    }


    static func loadUserPosts(userId: String, onSuccess: @escaping(_ posts: [PostModel])-> Void){

        PostService.PostsUserId(userId: userId).collection("posts").getDocuments{ (snapshot, error) in
            guard let snap = snapshot  else{
                print("Error")
                return
            }

            var posts = [PostModel]()

            for doc in snap.documents{
                let dict = doc.data()
                guard let post = try? PostModel.init(fromDictionary: dict) else{
                    continue
                }
                posts.append(post)
            }
            onSuccess(posts)
        }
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
        batch.commit { error in
            if let error = error {
                onError(error.localizedDescription)
                return
            }
            StorageService.storagePostId(postId: post.postId).delete { error in
                if let error = error {
                    print("Error deleting post image: \(error.localizedDescription)")
                }
            }
            onSuccess()
        }
    }

    static func getAllPosts(onSuccess: @escaping ([PostModel]) -> Void, onError: @escaping (String) -> Void) {
        allPosts.getDocuments { (snapshot, error) in
            if let error = error {
                onError("Postları alma hatası: \(error.localizedDescription)")
                return
            }

            guard let documents = snapshot?.documents else {
                onError("Postlar bulunamadı.")
                return
            }

            var allPosts = [PostModel]()

            for doc in documents{
                let dict = doc.data()
                guard let post = try? PostModel.init(fromDictionary: dict) else{
                    continue
                }
                allPosts.append(post)
            }
            onSuccess(allPosts)
        }
    }

}

