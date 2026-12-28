//
//  AccountService.swift
//  TakasMobil00
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

enum AccountService {
    /// Hesabı ve kullanıcının verilerini kalıcı olarak siler.
    /// Firebase silmeden önce yakın zamanda giriş yapılmasını istediği için şifre yeniden doğrulanır.
    static func deleteAccount(password: String) async throws {
        guard let user = Auth.auth().currentUser, let email = user.email else { return }
        try await user.reauthenticate(with: EmailAuthProvider.credential(withEmail: email, password: password))
        try await TradeService.closePendingOffers(of: user.uid)
        try await delete(try await ownedDocuments(of: user.uid))
        // Profil en sonda: önceki adım başarısız olursa kullanıcı yeniden deneyebilir.
        try await delete([AuthService.getUserId(userId: user.uid)])
        try await user.delete()
    }

    private static func ownedDocuments(of userId: String) async throws -> [DocumentReference] {
        var refs: [DocumentReference] = []
        var imageIds: [String] = []

        let posts = try await PostService.PostsUserId(userId: userId).collection("posts").getDocuments().documents
        for post in posts {
            refs += PostService.postReferences(ownerId: userId, postId: post.documentID)
            refs.append(PostService.TimelineUserId(userId: userId).collection("timeline").document(post.documentID))
            imageIds += (try? PostModel(fromDictionary: post.data()))?.photoIds ?? []
        }

        let inbox = try await ChatService.userMessages(userId: userId).getDocuments().documents
        for entry in inbox {
            let peerId = entry.documentID
            refs += try await ChatService.conversation(senderId: userId, recipientId: peerId).getDocuments().documents.map(\.reference)
            refs.append(ChatService.messagesId(senderId: userId, recipientId: peerId))
            refs.append(ChatService.messagesId(senderId: peerId, recipientId: userId))
        }

        refs += try await SafetyService.blockedUsers(of: userId).getDocuments().documents.map(\.reference)

        let profile = try await AuthService.getUserId(userId: userId).getDocument().data()
        imageIds.append(profile?["profileImageUrl"] as? String ?? "")
        refs += imageIds.filter { !$0.isEmpty && !$0.contains("/") }.map { StorageService.images.document($0) }
        return refs
    }

    /// Bir batch en fazla 500 işlem alır.
    private static func delete(_ refs: [DocumentReference]) async throws {
        for start in stride(from: 0, to: refs.count, by: 450) {
            let batch = AuthService.storeRoot.batch()
            for ref in refs[start..<min(start + 450, refs.count)] {
                batch.deleteDocument(ref)
            }
            try await batch.commit()
        }
    }
}
