//
//  StorageService.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.
//

import Foundation
import FirebaseFirestore

/// Fotoğrafları Firestore'da saklar. Cloud Storage ücretli plan istediği için kullanılmıyor.
/// `mediaUrl` ve `profileImageUrl` alanları `images` koleksiyonundaki belge kimliğini tutar.
/// İlan fotoğrafı ya önceden yüklenmiştir ya da yüklenecektir.
enum ListingPhotoSource {
    case stored(String)
    case new(Data)
}

class StorageService {
    static var images: CollectionReference {
        AuthService.storeRoot.collection("images")
    }

    /// Fotoğraflar değişmez (yeni fotoğraf yeni kimlik alır), bu yüzden önce cihazdaki kopya denenir.
    static func loadImage(id: String, completion: @escaping (Data?) -> Void) {
        guard !id.isEmpty, !id.contains("/") else {
            completion(nil)
            return
        }
        let ref = images.document(id)
        ref.getDocument(source: .cache) { snapshot, _ in
            if let data = snapshot?.data()?["data"] as? Data {
                completion(data)
                return
            }
            ref.getDocument(source: .server) { snapshot, _ in
                completion(snapshot?.data()?["data"] as? Data)
            }
        }
    }

    /// İlan ve fotoğrafları tek seferde yazılır; biri başarısız olursa hiçbiri kaydedilmez.
    static func savePost(owner: User, caption: String, geoLocation: String, description: String, category: ListingCategory, wantedCategories: [ListingCategory], photos: [Data], onSuccess: @escaping () -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        let batch = AuthService.storeRoot.batch()
        let photoIds = photos.map { addImage($0, ownerId: owner.uid, to: batch) }
        let postId = PostService.AllPosts.document().documentID
        let post = PostModel(
            caption: caption,
            likes: [:],
            geoLocation: geoLocation,
            description: description,
            ownerId: owner.uid,
            postId: postId,
            username: owner.username,
            profile: owner.profileImageUrl,
            mediaUrl: photoIds.first ?? "",
            date: Date().timeIntervalSince1970,
            likeCount: 0,
            mediaUrls: photoIds,
            category: category,
            wantedCategories: wantedCategories
        )

        do {
            let fields = try post.asDictionary()
            for ref in PostService.postReferences(ownerId: owner.uid, postId: postId) {
                batch.setData(fields, forDocument: ref)
            }
            batch.setData(fields, forDocument: PostService.TimelineUserId(userId: owner.uid).collection("timeline").document(postId))
            batch.commit { error in
                if let error = error {
                    onError(error.localizedDescription)
                } else {
                    PostService.lastChange = Date()
                    onSuccess()
                }
            }
        } catch {
            onError(error.localizedDescription)
        }
    }

    /// Çıkarılan fotoğraflar silinir, yeniler eklenir; sıra `photos` sırasıdır.
    static func updatePost(_ post: PostModel, caption: String, description: String, category: ListingCategory, wantedCategories: [ListingCategory], photos: [ListingPhotoSource], onSuccess: @escaping (PostModel) -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        let batch = AuthService.storeRoot.batch()
        let photoIds = photos.map { photo -> String in
            switch photo {
            case .stored(let id): return id
            case .new(let data): return addImage(data, ownerId: post.ownerId, to: batch)
            }
        }
        for id in post.photoIds where !photoIds.contains(id) && !id.contains("/") {
            batch.deleteDocument(images.document(id))
        }
        let fields: [String: Any] = [
            "caption": caption,
            "description": description,
            "category": category.rawValue,
            "wantedCategories": wantedCategories.map(\.rawValue),
            "mediaUrl": photoIds.first ?? "",
            "mediaUrls": photoIds
        ]
        for ref in PostService.postReferences(ownerId: post.ownerId, postId: post.postId) {
            batch.updateData(fields, forDocument: ref)
        }
        batch.commit { error in
            if let error = error {
                onError(error.localizedDescription)
                return
            }
            PostService.TimelineUserId(userId: post.ownerId).collection("timeline").document(post.postId).updateData(fields)
            PostService.lastChange = Date()
            let updated = PostModel(caption: caption, likes: post.likes, geoLocation: post.geoLocation, description: description, ownerId: post.ownerId, postId: post.postId, username: post.username, profile: post.profile, mediaUrl: photoIds.first ?? "", date: post.date, likeCount: post.likeCount, mediaUrls: photoIds, category: category, wantedCategories: wantedCategories)
            onSuccess(updated)
        }
    }

    private static func addImage(_ data: Data, ownerId: String, to batch: WriteBatch) -> String {
        let ref = images.document(UUID().uuidString)
        batch.setData(["ownerId": ownerId, "data": data], forDocument: ref)
        return ref.documentID
    }

    /// Profil fotoğrafı isteğe bağlıdır.
    static func createProfile(userId: String, username: String, country: String, imageData: Data?, onSuccess: @escaping (_ user: User) -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        let batch = AuthService.storeRoot.batch()
        let imageId = imageData.map { addImage($0, ownerId: userId, to: batch) } ?? ""
        let user = User(uid: userId, username: username, profileImageUrl: imageId, country: country)

        do {
            batch.setData(try user.asDictionary(), forDocument: AuthService.getUserId(userId: userId))
            batch.commit { error in
                if let error = error {
                    onError(error.localizedDescription)
                } else {
                    onSuccess(user)
                }
            }
        } catch {
            onError(error.localizedDescription)
        }
    }

    /// `imageData` nil ise mevcut profil fotoğrafı korunur.
    static func editProfile(user: User, username: String, country: String, imageData: Data?, onSuccess: @escaping (_ profileImageUrl: String?) -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        var fields: [String: Any] = ["username": username, "country": country]
        var newImageId: String?
        let batch = AuthService.storeRoot.batch()

        if let imageData = imageData {
            newImageId = addImage(imageData, ownerId: user.uid, to: batch)
            fields["profileImageUrl"] = newImageId
        }
        batch.updateData(fields, forDocument: AuthService.getUserId(userId: user.uid))

        batch.commit { error in
            if let error = error {
                onError(error.localizedDescription)
                return
            }
            AuthService.forgetProfile(userId: user.uid)
            if newImageId != nil {
                deleteImage(id: user.profileImageUrl)
            }
            onSuccess(newImageId)
        }
    }

    private static func deleteImage(id: String) {
        guard !id.isEmpty, !id.contains("/") else { return }
        images.document(id).delete { error in
            if let error = error {
                print("Error deleting image: \(error.localizedDescription)")
            }
        }
    }
}
