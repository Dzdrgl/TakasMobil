//
//  AuthService.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

class AuthService{
    
    static var storeRoot = Firestore.firestore()
    
    static func getUserId(userId: String) -> DocumentReference{
        return storeRoot.collection("users").document(userId)
    }
    /// Eski sürümler e-postayı herkesin okuyabildiği profil belgesine yazıyordu.
    static func removeStoredEmail(userId: String, profile: [String: Any]) {
        guard profile["email"] != nil else { return }
        getUserId(userId: userId).updateData(["email": FieldValue.delete()])
    }

    static func signUp(username: String, email: String, password: String, country: String, imageData: Data, onSuccess: @escaping (_ user: User) -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        let createProfile: (String) -> Void = { userId in
            StorageService.createProfile(userId: userId, username: username, country: country, imageData: imageData, onSuccess: onSuccess, onError: onError)
        }
        Auth.auth().createUser(withEmail: email, password: password) { authData, error in
            if let userId = authData?.user.uid {
                createProfile(userId)
            } else if let error = error, AuthErrorCode(rawValue: (error as NSError).code) == .emailAlreadyInUse {
                // Önceki kayıt profil kaydedilemeden yarıda kalmış olabilir.
                resumeSignUp(email: email, password: password, createProfile: createProfile, onSuccess: onSuccess, onError: onError)
            } else {
                onError(error.map(message(for:)) ?? "Kayıt tamamlanamadı.")
            }
        }
    }

    /// Hesap var ama profili yoksa kaydı tamamlar. Profili olan hesapta yalnızca giriş yapar.
    private static func resumeSignUp(email: String, password: String, createProfile: @escaping (String) -> Void, onSuccess: @escaping (User) -> Void, onError: @escaping (String) -> Void) {
        Auth.auth().signIn(withEmail: email, password: password) { authData, _ in
            guard let userId = authData?.user.uid else {
                onError("Bu e-posta zaten kayıtlı. Giriş yapmayı dene.")
                return
            }
            getUserId(userId: userId).getDocument { document, error in
                if let error = error {
                    onError(error.localizedDescription)
                } else if let data = document?.data(), let user = try? User(fromDictionary: data) {
                    onSuccess(user)
                } else {
                    createProfile(userId)
                }
            }
        }
    }

    static func signIn(email: String, password: String, onSuccess: @escaping (_ user: User) -> Void, onError: @escaping (_ errorMessage: String) -> Void) {
        Auth.auth().signIn(withEmail: email, password: password) { authData, error in
            guard let userId = authData?.user.uid else {
                onError(error.map(message(for:)) ?? "Giriş yapılamadı.")
                return
            }
            getUserId(userId: userId).getDocument { document, error in
                if let error = error {
                    onError(error.localizedDescription)
                } else if let data = document?.data() {
                    if let user = try? User(fromDictionary: data) {
                        onSuccess(user)
                    } else {
                        onError("Profil bilgileri okunamadı.")
                    }
                } else {
                    try? Auth.auth().signOut()
                    onError("Kaydın yarıda kalmış. Aynı e-posta ve şifreyle yeniden kayıt olarak tamamlayabilirsin.")
                }
            }
        }
    }

    /// Firebase'in İngilizce hata metinleri yerine gösterilir.
    static func message(for error: Error) -> String {
        switch AuthErrorCode(rawValue: (error as NSError).code) {
        case .invalidCredential, .wrongPassword, .userNotFound: return "E-posta veya şifre hatalı."
        case .invalidEmail: return "Geçerli bir e-posta adresi gir."
        case .weakPassword: return "Şifre en az 6 karakter olmalı."
        case .emailAlreadyInUse: return "Bu e-posta zaten kayıtlı."
        case .networkError: return "İnternet bağlantını kontrol et."
        case .tooManyRequests: return "Çok fazla deneme yapıldı. Biraz sonra tekrar dene."
        case .userDisabled: return "Bu hesap kapatılmış."
        default: return error.localizedDescription
        }
    }
    
    static func getUserData(userId: String, completion: @escaping (Result<UserData, Error>) -> Void) {
        let userRef = storeRoot.collection("users").document(userId)
        userRef.getDocument { (document, error) in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let document = document, document.exists,
                  let country = document.data()?["country"] as? String,
                  let username = document.data()?["username"] as? String,
                  let profileImageUrl = document.data()?["profileImageUrl"] as? String else {
                
                let error = NSError(domain: "UserDataError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Kullanici bilgileri bulunamadı."])
                completion(.failure(error))
                return
            }
            
            let userData = UserData(profileImageUrl: profileImageUrl, username: username, country: country)
            completion(.success(userData))
        }
    }
    
    static func userData(userId: String, completion: @escaping (Result<User, Error>) -> Void) {
        let userRef = storeRoot.collection("users").document(userId)
        userRef.getDocument { (document, error) in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let document = document, document.exists,
                  let uid = document.data()?["uid"] as? String,
                  let country = document.data()?["country"] as? String,
                  let username = document.data()?["username"] as? String,
                  let profileImageUrl = document.data()?["profileImageUrl"] as? String else {
                
                let error = NSError(domain: "UserDataError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Kullanici bilgileri bulunamadı."])
                completion(.failure(error))
                return
            }
            
            let userData = User(uid: uid, username: username, profileImageUrl: profileImageUrl, country: country)
            completion(.success(userData))
        }
    }
   
}
