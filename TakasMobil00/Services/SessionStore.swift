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
    /// Açılışta kayıtlı oturum aranırken giriş ekranı görünmesin.
    @Published private(set) var isRestoring = true
    @Published private(set) var blockedUserIds: Set<String> = []
    private var blockListener: ListenerRegistration?
    private var handle: AuthStateDidChangeListenerHandle?
    
    func listen() {
        guard handle == nil else { return }
        handle = Auth.auth().addStateDidChangeListener { auth, user in
            self.listenBlocked(userId: user?.uid)
            if let user = user {
                self.restoreSession(userId: user.uid)
            } else {
                self.session = nil
                self.isRestoring = false
            }
        }
    }

    /// Önce cihazdaki profil gösterilir, böylece açılış ağı beklemez; ardından sunucudan güncellenir.
    private func restoreSession(userId: String) {
        let profile = AuthService.getUserId(userId: userId)
        profile.getDocument(source: .cache) { [weak self] document, _ in
            self?.apply(document?.data(), userId: userId)
            profile.getDocument(source: .server) { document, _ in
                if let data = document?.data() {
                    AuthService.removeStoredEmail(userId: userId, profile: data)
                }
                self?.apply(document?.data(), userId: userId)
                self?.isRestoring = false
            }
        }
    }

    private func apply(_ data: [String: Any]?, userId: String) {
        guard Auth.auth().currentUser?.uid == userId,
              let data = data, let user = try? User(fromDictionary: data) else { return }
        if session != user { session = user }
        isRestoring = false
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
