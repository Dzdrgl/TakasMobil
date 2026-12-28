//
//  ChatView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.


import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct ChatView: View {
    @EnvironmentObject var sessionStore: SessionStore
    
    let user: User
    /// Sohbet bir ilandan açıldıysa üstte gösterilir.
    var post: PostModel?

    @State private var message: String = ""
    @State private var sentChats: [Chat] = []
    @State private var receivedChats: [Chat] = []
    @State private var listeners: [ListenerRegistration] = []
    @State private var showAlert = false
    @State private var error = ""

    private var allChats: [Chat] {
        (sentChats + receivedChats).sorted { $0.timestamp < $1.timestamp }
    }

    private var trimmedMessage: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if let post = post {
                ListingRow(caption: post.caption, mediaUrl: post.mediaUrl)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(.blue.opacity(0.2))
            }
            messageList
            HStack {
                TextField("Mesaj yaz", text: $message)
                    .textFieldStyle(.roundedBorder)
                
                Button(action: sendMessage) {
                    Image(systemName: "paperplane.fill")
                        .foregroundStyle(.blue)
                }
                .disabled(trimmedMessage.isEmpty)
                .accessibilityLabel("Gönder")
            }
            .padding()
        }
        .background(BackgroundRadial.gradient.opacity(0.2))
        .navigationTitle(user.username)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                NavigationLink(destination: ProfileView(user: user)) {
                    HStack(spacing: 8) {
                        AvatarView(user: user, size: 28)
                        Text(user.username)
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                    }
                }
                .accessibilityHint("Profilini açar")
            }
        }
        .alert("Hata", isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(error)
        }
        .onAppear(perform: startListening)
        .onDisappear(perform: stopListening)
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(allChats) { chat in
                        MessageBubble(chat: chat)
                            .padding(.horizontal, 8)
                    }
                }
                .padding(.vertical, 10)
            }
            .onChange(of: allChats.last?.id) { lastId in
                if let lastId = lastId {
                    proxy.scrollTo(lastId, anchor: .bottom)
                }
            }
        }
    }

    private func startListening() {
        stopListening()
        guard let myId = Auth.auth().currentUser?.uid else { return }
        listeners = [
            ChatService.getConversations(senderId: myId, recipientId: user.uid, onSuccess: { sentChats = $0 }, onError: show),
            ChatService.getConversations(senderId: user.uid, recipientId: myId, onSuccess: { receivedChats = $0 }, onError: show)
        ]
    }

    private func stopListening() {
        listeners.forEach { $0.remove() }
        listeners = []
    }
    
    private func sendMessage() {
        let text = trimmedMessage
        guard !text.isEmpty, let sender = sessionStore.session else { return }
        message = ""

        ChatService.sendMessage(text, from: sender, to: user, onSuccess: {}, onError: { errorMessage in
            // Yazılan metin kaybolmasın.
            if message.isEmpty { message = text }
            show(errorMessage)
        })
    }

    private func show(_ errorMessage: String) {
        error = errorMessage
        showAlert = true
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
                    .foregroundStyle(.white)
                    .background(chat.isCurrentUser ? Color.blue : Color.gray)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                
                Text(Date(timeIntervalSince1970: chat.timestamp).timeAgo())
                    .font(.footnote)
                    .fontWeight(.thin)
                    .foregroundStyle(.gray)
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
