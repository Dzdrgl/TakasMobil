//
//  TradeService.swift
//  TakasMobil00
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

enum TradeError: Int, Error {
    case notSignedIn = 1
    case ownListing
    case alreadyOffered
    case listingUnavailable
    case offerNotFound
    case notAllowed

    var message: String {
        switch self {
        case .notSignedIn: return "Oturum bulunamadı."
        case .ownListing: return "Kendi ilanına teklif gönderemezsin."
        case .alreadyOffered: return "Bu ilan için aynı teklifi zaten gönderdin."
        case .listingUnavailable: return "İlanlardan biri silinmiş veya takas edilmiş."
        case .offerNotFound: return "Teklif bulunamadı."
        case .notAllowed: return "Bu teklif artık değiştirilemez."
        }
    }

    var nsError: NSError {
        NSError(domain: "TradeError", code: rawValue, userInfo: [NSLocalizedDescriptionKey: message])
    }
}

class TradeService {
    static var offers: CollectionReference {
        AuthService.storeRoot.collection("tradeOffers")
    }

    static func sendOffer(offered: PostModel, requested: PostModel, onSuccess: @escaping () -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        guard let userId = Auth.auth().currentUser?.uid, offered.ownerId == userId else {
            onError(TradeError.notSignedIn.message)
            return
        }
        guard requested.ownerId != userId else {
            onError(TradeError.ownListing.message)
            return
        }

        let offer = TradeOffer(offered: offered.tradeListing, requested: requested.tradeListing)
        let offerRef = offers.document(offer.id)

        runTransaction({ transaction in
            let existing = try transaction.getDocument(offerRef)
            if let data = existing.data(),
               let current = try? TradeOffer(fromDictionary: data),
               current.status == .pending {
                throw TradeError.alreadyOffered.nsError
            }
            try requireAvailable([offer.offered, offer.requested], in: transaction)
            transaction.setData(try offer.asDictionary(), forDocument: offerRef)
        }, onSuccess: onSuccess, onError: onError)
    }

    /// Kabulde teklif ve iki ilan aynı transaction içinde güncellenir; bir ilan iki kez takas edilemez.
    static func updateStatus(offerId: String, to newStatus: TradeOfferStatus, onSuccess: @escaping () -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        guard let userId = Auth.auth().currentUser?.uid else {
            onError(TradeError.notSignedIn.message)
            return
        }
        let offerRef = offers.document(offerId)

        runTransaction({ transaction in
            guard let data = try transaction.getDocument(offerRef).data() else {
                throw TradeError.offerNotFound.nsError
            }
            let offer = try TradeOffer(fromDictionary: data)
            guard offer.canTransition(to: newStatus, by: userId) else {
                throw TradeError.notAllowed.nsError
            }

            if newStatus == .accepted {
                let listings = [offer.offered, offer.requested]
                try requireAvailable(listings, in: transaction)
                for listing in listings {
                    for ref in PostService.postReferences(ownerId: listing.ownerId, postId: listing.postId) {
                        transaction.updateData(["isTraded": true, "tradeOfferId": offer.id], forDocument: ref)
                    }
                }
            }
            transaction.updateData(["status": newStatus.rawValue], forDocument: offerRef)
        }, onSuccess: onSuccess, onError: onError)
    }

    static func listenIncoming(userId: String, onChange: @escaping ([TradeOffer]) -> Void, onError: @escaping (_ errorMessage: String) -> Void) -> ListenerRegistration {
        listen(to: offers.whereField("toUserId", isEqualTo: userId), onChange: onChange, onError: onError)
    }

    static func listenOutgoing(userId: String, onChange: @escaping ([TradeOffer]) -> Void, onError: @escaping (_ errorMessage: String) -> Void) -> ListenerRegistration {
        listen(to: offers.whereField("fromUserId", isEqualTo: userId), onChange: onChange, onError: onError)
    }

    /// Bekleyen teklifleri kapatır: gönderilenler iptal edilir, gelenler reddedilir.
    /// `otherUserId` verilirse yalnızca o kullanıcıyla olanlar kapanır.
    static func closePendingOffers(of userId: String, with otherUserId: String? = nil) async throws {
        let outgoing = try await offers.whereField("fromUserId", isEqualTo: userId).getDocuments().documents
        let incoming = try await offers.whereField("toUserId", isEqualTo: userId).getDocuments().documents
        let batch = AuthService.storeRoot.batch()
        for document in outgoing + incoming {
            guard let offer = try? TradeOffer(fromDictionary: document.data()), offer.status == .pending else { continue }
            let isOutgoing = offer.fromUserId == userId
            if let otherUserId = otherUserId, (isOutgoing ? offer.toUserId : offer.fromUserId) != otherUserId { continue }
            let status: TradeOfferStatus = isOutgoing ? .cancelled : .rejected
            batch.updateData(["status": status.rawValue], forDocument: offers.document(offer.id))
        }
        try await batch.commit()
    }

    // MARK: - Yardımcılar

    private static func listen(to query: Query, onChange: @escaping ([TradeOffer]) -> Void, onError: @escaping (String) -> Void) -> ListenerRegistration {
        query.addSnapshotListener { snapshot, error in
            if let error = error {
                onError(error.localizedDescription)
                return
            }
            let offers = (snapshot?.documents ?? []).compactMap { try? TradeOffer(fromDictionary: $0.data()) }
            // Sıralama istemcide: sorguda yapılsaydı bileşik indeks gerekirdi.
            onChange(offers.sorted { $0.createdAt > $1.createdAt })
        }
    }

    private static func requireAvailable(_ listings: [TradeListing], in transaction: Transaction) throws {
        for listing in listings {
            let snapshot = try transaction.getDocument(PostService.AllPosts.document(listing.postId))
            guard let data = snapshot.data(), data["isTraded"] as? Bool != true else {
                throw TradeError.listingUnavailable.nsError
            }
        }
    }

    private static func runTransaction(_ body: @escaping (Transaction) throws -> Void, onSuccess: @escaping () -> Void, onError: @escaping (String) -> Void) {
        AuthService.storeRoot.runTransaction({ transaction, errorPointer -> Any? in
            do {
                try body(transaction)
            } catch {
                errorPointer?.pointee = error as NSError
            }
            return nil
        }) { _, error in
            if let error = error as NSError? {
                let isDenied = error.domain == FirestoreErrorDomain && error.code == FirestoreErrorCode.permissionDenied.rawValue
                onError(isDenied ? "Bu işlem için iznin yok." : error.localizedDescription)
            } else {
                PostService.lastChange = Date()
                onSuccess()
            }
        }
    }
}
