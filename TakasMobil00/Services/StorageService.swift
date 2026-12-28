//
//  StorageService.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

/// Fotoğrafları Firestore'da saklar. Cloud Storage ücretli plan istediği için kullanılmıyor.
/// `mediaUrl` ve `profileImageUrl` alanları `images` koleksiyonundaki belge kimliğini tutar.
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

    /// İlan ve fotoğrafı tek seferde yazılır; biri başarısız olursa hiçbiri kaydedilmez.
    static func savePost(caption: String, geoLocation: String, description: String, category: ListingCategory, wantedCategories: [ListingCategory], imageData: Data, onSuccess: @escaping () -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        guard let user = Auth.auth().currentUser else {
            onError("Oturum bulunamadı.")
            return
        }
        guard let image = imageData.compressedForUpload() else {
            onError("Fotoğraf işlenemedi. Lütfen başka bir fotoğraf dene.")
            return
        }

        let imageRef = images.document(UUID().uuidString)
        let postId = PostService.AllPosts.document().documentID
        let post = PostModel(
            caption: caption,
            likes: [:],
            geoLocation: geoLocation,
            description: description,
            ownerId: user.uid,
            postId: postId,
            username: user.displayName ?? "",
            profile: user.photoURL?.absoluteString ?? "",
            mediaUrl: imageRef.documentID,
            date: Date().timeIntervalSince1970,
            likeCount: 0,
            category: category,
            wantedCategories: wantedCategories
        )

        do {
            let fields = try post.asDictionary()
            let batch = AuthService.storeRoot.batch()
            batch.setData(["ownerId": user.uid, "data": image], forDocument: imageRef)
            for ref in PostService.postReferences(ownerId: user.uid, postId: postId) {
                batch.setData(fields, forDocument: ref)
            }
            batch.setData(fields, forDocument: PostService.TimelineUserId(userId: user.uid).collection("timeline").document(postId))
            batch.commit { error in
                if let error = error {
                    onError(error.localizedDescription)
                } else {
                    onSuccess()
                }
            }
        } catch {
            onError(error.localizedDescription)
        }
    }

    static func createProfile(userId: String, username: String, country: String, imageData: Data, onSuccess: @escaping (_ user: User) -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        guard let image = imageData.compressedForUpload() else {
            onError("Fotoğraf işlenemedi. Lütfen başka bir fotoğraf dene.")
            return
        }
        let imageRef = images.document(UUID().uuidString)
        let user = User(uid: userId, username: username, profileImageUrl: imageRef.documentID, country: country)

        do {
            let batch = AuthService.storeRoot.batch()
            batch.setData(["ownerId": userId, "data": image], forDocument: imageRef)
            batch.setData(try user.asDictionary(), forDocument: AuthService.getUserId(userId: userId))
            commitProfile(batch, username: username, imageId: imageRef.documentID, onSuccess: { onSuccess(user) }, onError: onError)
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
            guard let image = imageData.compressedForUpload() else {
                onError("Fotoğraf işlenemedi. Lütfen başka bir fotoğraf dene.")
                return
            }
            let imageRef = images.document(UUID().uuidString)
            batch.setData(["ownerId": user.uid, "data": image], forDocument: imageRef)
            fields["profileImageUrl"] = imageRef.documentID
            newImageId = imageRef.documentID
        }
        batch.updateData(fields, forDocument: AuthService.getUserId(userId: user.uid))

        commitProfile(batch, username: username, imageId: newImageId, onSuccess: {
            if newImageId != nil {
                deleteImage(id: user.profileImageUrl)
            }
            onSuccess(newImageId)
        }, onError: onError)
    }

    private static func deleteImage(id: String) {
        guard !id.isEmpty, !id.contains("/") else { return }
        images.document(id).delete { error in
            if let error = error {
                print("Error deleting image: \(error.localizedDescription)")
            }
        }
    }

    /// Profil belgesini yazar, ardından Auth'taki adı ve fotoğrafı eşitler.
    private static func commitProfile(_ batch: WriteBatch, username: String, imageId: String?, onSuccess: @escaping () -> Void, onError: @escaping (String) -> Void) {
        guard let changeRequest = Auth.auth().currentUser?.createProfileChangeRequest() else {
            onError("Oturum bulunamadı.")
            return
        }
        changeRequest.displayName = username
        if let imageId = imageId {
            changeRequest.photoURL = URL(string: imageId)
        }
        batch.commit { error in
            if let error = error {
                onError(error.localizedDescription)
                return
            }
            changeRequest.commitChanges { error in
                if let error = error {
                    onError(error.localizedDescription)
                } else {
                    onSuccess()
                }
            }
        }
    }
}
