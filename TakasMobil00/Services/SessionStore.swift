//
//  SessionStore.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.
//

import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

class SessionStore: ObservableObject {
    @Published var session: User?
    @Published private(set) var blockedUserIds: Set<String> = []
    private var blockListener: ListenerRegistration?
    private var handle: AuthStateDidChangeListenerHandle?
    
    func listen() {
        guard handle == nil else { return }
        handle = Auth.auth().addStateDidChangeListener { auth, user in
            self.listenBlocked(userId: user?.uid)
            if let user = user {
                let firestoreUserId = AuthService.getUserId(userId: user.uid)
                firestoreUserId.getDocument { document, error in
                    if let dict = document?.data() {
                        AuthService.removeStoredEmail(userId: user.uid, profile: dict)
                        guard let decodedUser = try? User(fromDictionary: dict) else { return }
                        self.session = decodedUser
                    }
                }
            } else {
                self.session = nil
            }
        }
    }
    
    func isBlocked(_ userId: String) -> Bool {
        blockedUserIds.contains(userId)
    }

    private func listenBlocked(userId: String?) {
        blockListener?.remove()
        blockListener = nil
        blockedUserIds = []
        guard let userId = userId else { return }
        blockListener = SafetyService.listenBlocked(userId: userId) { [weak self] in
            self?.blockedUserIds = $0
        }
    }

    func logOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            // Handle error
        }
    }
}
