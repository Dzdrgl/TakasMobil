//
//  ChatsView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/12/23.
//
import SwiftUI
import FirebaseAuth
import SDWebImageSwiftUI

struct ChatListView: View {
    var gradient: LinearGradient{
        return LinearGradient(gradient: Gradient(colors: [Color.blue, Color.gray, Color.blue]), startPoint: .top, endPoint: .bottom)
    }
    
    @StateObject private var inbox = ChatInbox()
    
    private let gridItems: [GridItem] = [
        GridItem(.flexible(), spacing: 1),
    ]
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: gridItems, spacing: 5) {
                    ForEach(inbox.previews) { preview in
                        NavigationLink(destination: ChatView(user: preview.user)) {
                            UserRowView(user: preview.user, lastMessage: preview.message.lastMessage)
                        }
                        .padding(.horizontal, 10)
                    }
                }
                .padding(.top, 10)

                if let error = inbox.errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .padding()
                } else if inbox.previews.isEmpty {
                    Text("Henüz mesajın yok. Bir ilandan veya profilden mesaj gönderebilirsin.")
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }
            .navigationTitle("Chat")
            .navigationBarBackButtonHidden(true)
            .background(gradient.opacity(0.5))
            
        }
        .onAppear { inbox.start() }
        .onDisappear { inbox.stop() }
    }
}

struct UserRowView: View {
    let user: User
    let lastMessage: String
    
    var body: some View {
        HStack {
            WebImage(url: URL(string: user.profileImageUrl))
                .resizable()
                .placeholder(Image(systemName: "person"))
                .scaledToFit()
                .frame(width: 40, height: 40)
                .clipShape(Circle())
                .shadow(color: .gray, radius: 3)
            
            VStack(alignment: .leading) {
                Text(user.username)
                    .fontWeight(.semibold)
                Text(lastMessage)
                    .font(.footnote)
                    .lineLimit(1)
            }
            
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .foregroundColor(.black)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.blue.opacity(0.5))
        .clipShape(Capsule())
    }
}
