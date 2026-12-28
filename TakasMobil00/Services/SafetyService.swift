//
//  SafetyService.swift
//  TakasMobil00
//

import Foundation
import FirebaseFirestore

/// Kullanıcı engelleme ve şikâyet. Engeli güvenlik kuralları da uygular.
enum SafetyService {
    static func blockedUsers(of userId: String) -> CollectionReference {
        AuthService.storeRoot.collection("blocks").document(userId).collection("blocked")
    }

    /// Engeller ve iki kişi arasındaki bekleyen teklifleri kapatır.
    static func block(_ blockedId: String, by userId: String) async throws {
        try await blockedUsers(of: userId).document(blockedId).setData(["createdAt": Date().timeIntervalSince1970])
        try await TradeService.closePendingOffers(of: userId, with: blockedId)
    }

    static func unblock(_ blockedId: String, by userId: String) async throws {
        try await blockedUsers(of: userId).document(blockedId).delete()
    }

    static func listenBlocked(userId: String, onChange: @escaping (Set<String>) -> Void) -> ListenerRegistration {
        blockedUsers(of: userId).addSnapshotListener { snapshot, _ in
            guard let snapshot = snapshot else { return }
            onChange(Set(snapshot.documents.map(\.documentID)))
        }
    }

    /// Aynı hedef için tek kayıt tutulur; yeniden şikâyet öncekini günceller.
    static func report(userId reportedUserId: String, postId: String?, reason: ReportReason, by reporterId: String) async throws {
        let reportId = "\(reporterId)_\(postId ?? reportedUserId)"
        try await AuthService.storeRoot.collection("reports").document(reportId).setData([
            "reporterId": reporterId,
            "reportedUserId": reportedUserId,
            "postId": postId ?? "",
            "reason": reason.rawValue,
            "createdAt": Date().timeIntervalSince1970
        ])
    }
}
