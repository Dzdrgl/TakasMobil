//
//  ChatView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.


import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import SDWebImageSwiftUI
struct ChatView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.presentationMode) var presentationMode
    
    var user: User
    @State private var message: String = ""
    @State private var chats: [Chat] = []
    @State private var recipientChats: [Chat] = []
    @State private var listeners: [ListenerRegistration] = []
    @State private var allChat: [Chat] = []
    
    var body: some View {
        VStack {
            HStack {
                Button(action: {
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "chevron.backward")
                        .frame(width: 30, height: 30)
                }
                Spacer()
                WebImage(url: URL(string: user.profileImageUrl))
                    .resizable()
                    .placeholder(Image(systemName: "person"))
                    .scaledToFit()
                    .clipShape(Circle())
                    .frame(width: 30, height: 30)
                Text(user.username)
                    .font(.title2)
                Spacer()
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(allChat) { chat in
                        MessageBubble(chat: chat)
                            .padding(.leading, 8)
                            .padding(.trailing, 8)
                    }
                }
            }
            .padding(.vertical, 10)
            
            HStack {
                TextField("Type a message", text: $message)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button(action: {
                    sendMessage()
                }) {
                    Image(systemName: "paperplane.fill")
                        .foregroundColor(.blue)
                }
            }
            .padding()
            
        }
        .background(BackgroundRadial.gradient.opacity(0.2))
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .onAppear {
            stopListeningForMessages()
            loadUserChats(senderId: Auth.auth().currentUser!.uid, recipientId: user.uid)
            loadRecipientChats(senderId: user.uid, recipientId: Auth.auth().currentUser!.uid)
        }
        .onDisappear {
            stopListeningForMessages()
        }
    }
    
    
    @MainActor func loadUserChats(senderId: String, recipientId: String) {
        let listener = ChatService.getConversations(senderId: senderId, recipientId: recipientId) { chats in
            self.chats = chats
            updateAllChat()
        } onError: { error in
            print(error)
        }
        listeners.append(listener)
    }
    
    @MainActor func loadRecipientChats(senderId: String, recipientId: String) {
        let listener = ChatService.getConversations(senderId: senderId, recipientId: recipientId) { chats in
            self.recipientChats = chats
            updateAllChat()
        } onError: { error in
            print(error)
        }
        listeners.append(listener)
    }
    
    func updateAllChat() {
        allChat = (chats + recipientChats).sorted(by: { $0.timestamp < $1.timestamp })
    }
    
    func sendMessage() {
        guard !message.isEmpty, Auth.auth().currentUser != nil else {
            return
        }
        
        ChatService.sendMessage(
            message: message,
            recipientId: user.uid,
            recipientProfileUrl: user.profileImageUrl,
            recipientUsername: user.username,
            onSuccess: {
                self.message = ""
            },
            onError: { error in
                print("Error sending message: \(error)")
            }
        )
    }
    
    func stopListeningForMessages() {
        listeners.forEach { $0.remove() }
        listeners = []
    }
}
struct MessageBubble: View {
    var chat: Chat

    @ViewBuilder
    var body: some View {
        HStack {
            if chat.isCurrentUser {
                Spacer()
            }
            
            VStack(alignment: chat.isCurrentUser ? .trailing : .leading) {
                Text(chat.textMessage)
                    .padding(8)
                    .foregroundColor(.white)
                    .background(chat.isCurrentUser ? Color.blue : Color.gray)
                    .clipShape(Capsule())
                
                Text(Date(timeIntervalSince1970: chat.timestamp).timeAgo())
                    .font(.footnote)
                    .fontWeight(.thin)
                    .foregroundColor(.gray)
            }
            .alignmentGuide(chat.isCurrentUser ? .trailing : .leading) { _ in
                0
            }

            if !chat.isCurrentUser {
                Spacer()
            }
        }
    }
}
//extension Date {
//    func timeAgo(shortened: Bool = false) -> String {
//        let formatter = RelativeDateTimeFormatter()
//        formatter.unitsStyle = shortened ? .abbreviated : .full
//        return formatter.localizedString(for: self, relativeTo: Date())
//    }
//}
