//
//  ChatService.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/25/23.
//

import FirebaseAuth
import FirebaseFirestore
import Foundation
import Combine



class ChatService: ObservableObject {
    
    @Published var userChats: [Chat] = []
    
    static let chatCollection = AuthService.storeRoot.collection("chats")
    static let messagesCollection = AuthService.storeRoot.collection("messages")
    static let conversationCollection = AuthService.storeRoot.collection("conversation")
    
    static func conversation(senderId: String, recipientId: String) -> CollectionReference {
        return chatCollection.document(senderId).collection("chats").document(recipientId).collection("conversation")
    }
    
    static func userMessages(userId: String) -> CollectionReference {
        return messagesCollection.document(userId).collection("messages")
    }
    
    static func messagesId(senderId: String, recipientId: String) -> DocumentReference {
        return messagesCollection.document(senderId).collection("messages").document(recipientId)
    }
    
    static func sendMessage(message: String, recipientId: String, recipientProfileUrl: String, recipientUsername: String, onSuccess: @escaping () -> Void, onError: @escaping (_ error: String) -> Void) {
        guard let senderId = Auth.auth().currentUser?.uid,
              let senderUsername = Auth.auth().currentUser?.displayName,
              let senderProfileUrl = Auth.auth().currentUser?.photoURL else {
            print("Sender information not found")
            return
        }
        
        let messageId = ChatService.conversation(senderId: senderId, recipientId: recipientId).document().documentID
        
        let chat = Chat(
            messageId: messageId,
            textMessage: message,
            senderProfileUrl: senderProfileUrl.absoluteString,
            senderId: senderId,
            senderUsername: senderUsername,
            recipientProfileUrl: recipientProfileUrl,
            recipientId: recipientId,
            recipientUsername: recipientUsername,
            timestamp: Date().timeIntervalSince1970,
            isPhoto: false
        )
        
        guard let dict = try? chat.asDictionary() else {
            print("Failed to convert chat to dictionary")
            return
        }
        
        ChatService.conversation(senderId: senderId, recipientId: recipientId).document(messageId).setData(dict) { error in
            if let error = error {
                onError(error.localizedDescription)
                return
            }
            
            let senderMessage = Message(
                lastMessage: message,
                isPhoto: false,
                timestamp: Date().timeIntervalSince1970,
                userId: senderId,
                userName: senderUsername,
                profileUrl: senderProfileUrl.absoluteString
            )
            
            guard let senderDict = try? senderMessage.asDictionary() else {
                print("Failed to convert sender message to dictionary")
                return
            }
            
            let recipientMessage = Message(
                lastMessage: message,
                isPhoto: false,
                timestamp: Date().timeIntervalSince1970,
                userId: recipientId,
                userName: recipientUsername,
                profileUrl: recipientProfileUrl
            )
            
            guard let recipientDict = try? recipientMessage.asDictionary() else {
                print("Failed to convert recipient message to dictionary")
                return
            }
            
            // Herkesin gelen kutusunda karşı tarafın bilgisi durur.
            ChatService.messagesId(senderId: senderId, recipientId: recipientId).setData(recipientDict)
            ChatService.messagesId(senderId: recipientId, recipientId: senderId).setData(senderDict)
            
            onSuccess()
        }
    }
    
    @MainActor
    static func getConversations(senderId: String, recipientId: String, onSuccess: @escaping ([Chat]) -> Void, onError: @escaping (_ error: String) -> Void) -> ListenerRegistration {
        return ChatService.conversation(senderId: senderId, recipientId: recipientId).addSnapshotListener { snapshot, error in
            if let error = error {
                onError(error.localizedDescription)
                return
            }
            
            guard let snapshot = snapshot else {
                onError("Unknown error occurred.")
                return
            }
            
            let chats = snapshot.documents.compactMap { document -> Chat? in
                guard let dict = document.data() as? [String: Any] else {
                    return nil
                }
                
                return try? Chat(fromDictionary: dict)
            }
            
            onSuccess(chats)
        }
    }


    
    /// Gelen kutusunu dinler. Belge kimliği karşı tarafın uid'sidir.
    static func listenInbox(userId: String, onChange: @escaping ([(userId: String, message: Message)]) -> Void, onError: @escaping (_ error: String) -> Void) -> ListenerRegistration {
        userMessages(userId: userId).order(by: "timestamp", descending: true).addSnapshotListener { snapshot, error in
            guard let snapshot = snapshot else {
                onError(error?.localizedDescription ?? "Unknown error occurred.")
                return
            }
            onChange(snapshot.documents.compactMap { document in
                guard let message = try? Message(fromDictionary: document.data()) else { return nil }
                return (userId: document.documentID, message: message)
            })
        }
    }
}

struct ChatPreview: Identifiable {
    var user: User
    var message: Message
    var id: String { user.uid }
}

class ChatInbox: ObservableObject {
    @Published var previews: [ChatPreview] = []
    @Published var errorMessage: String?

    private var entries: [(userId: String, message: Message)] = []
    private var users: [String: User] = [:]
    private var listener: ListenerRegistration?

    func start() {
        guard listener == nil, let userId = Auth.auth().currentUser?.uid else { return }
        listener = ChatService.listenInbox(userId: userId, onChange: { [weak self] entries in
            self?.errorMessage = nil
            self?.entries = entries
            self?.loadMissingUsers()
            self?.rebuild()
        }, onError: { [weak self] error in
            self?.errorMessage = error
        })
    }

    func stop() {
        listener?.remove()
        listener = nil
    }

    private func loadMissingUsers() {
        for entry in entries where users[entry.userId] == nil {
            AuthService.userData(userId: entry.userId) { [weak self] result in
                if case .success(let user) = result {
                    self?.users[entry.userId] = user
                    self?.rebuild()
                }
            }
        }
    }

    private func rebuild() {
        previews = entries.compactMap { entry in
            users[entry.userId].map { ChatPreview(user: $0, message: entry.message) }
        }
    }
}
