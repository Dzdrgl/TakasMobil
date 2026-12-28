//
//  TradeOffer.swift
//  TakasMobil00
//

import Foundation

enum TradeOfferStatus: String, Codable {
    case pending
    case accepted
    case rejected
    case cancelled

    var title: String {
        switch self {
        case .pending: return "Bekliyor"
        case .accepted: return "Kabul edildi"
        case .rejected: return "Reddedildi"
        case .cancelled: return "İptal edildi"
        }
    }
}

/// Teklif anındaki ilan bilgisi. İlan sonradan silinse de teklif geçmişi okunabilir kalır.
struct TradeListing: Codable, Hashable {
    var postId: String
    var ownerId: String
    var username: String
    var caption: String
    var mediaUrl: String
}

struct TradeOffer: Codable, Identifiable, Hashable {
    var id: String
    // Firestore sorguları ve güvenlik kuralları için üst seviyede tutuluyor.
    var fromUserId: String
    var toUserId: String
    var offered: TradeListing
    var requested: TradeListing
    var status: TradeOfferStatus
    var createdAt: Double

    init(offered: TradeListing, requested: TradeListing, createdAt: Double = Date().timeIntervalSince1970) {
        self.id = TradeOffer.makeId(offeredPostId: offered.postId, requestedPostId: requested.postId)
        self.fromUserId = offered.ownerId
        self.toUserId = requested.ownerId
        self.offered = offered
        self.requested = requested
        self.status = .pending
        self.createdAt = createdAt
    }

    /// Aynı iki ilan için tek belge olsun diye kimlik ilanlardan üretiliyor.
    static func makeId(offeredPostId: String, requestedPostId: String) -> String {
        "\(offeredPostId)_\(requestedPostId)"
    }

    /// Yalnızca bekleyen teklif değişebilir: alıcı kabul/ret verir, gönderen iptal eder.
    func canTransition(to newStatus: TradeOfferStatus, by userId: String) -> Bool {
        guard status == .pending else { return false }
        switch newStatus {
        case .accepted, .rejected: return userId == toUserId
        case .cancelled: return userId == fromUserId
        case .pending: return false
        }
    }
}
