//
//  SessionStore.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.
//

import Foundation
import Combine
import FirebaseAuth

class SessionStore: ObservableObject {
    @Published var session: User?
    private var handle: AuthStateDidChangeListenerHandle?
    
    func listen() {
        guard handle == nil else { return }
        handle = Auth.auth().addStateDidChangeListener { auth, user in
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
    
    func logOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            // Handle error
        }
    }
}
