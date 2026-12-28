//
//  ProfileView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//

import SwiftUI
import FirebaseAuth

struct ProfileView: View {
    
    var gradient: LinearGradient{
        return LinearGradient(gradient: Gradient(colors: [Color.gray, Color.blue]), startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    
    @EnvironmentObject var sessionStore: SessionStore
    var user : User
    @State private var userPosts : [PostModel] = []
    
    private let gridItem: [GridItem] = [
        .init(.flexible(),spacing: 2),
        .init(.flexible(),spacing: 2),
        .init(.flexible(),spacing: 2)
    ]
    
    var body: some View {
        
        ScrollView{
            VStack{
                HStack{
                    VStack{
                        StoredImage(id: user.profileImageUrl, placeholder: "person")
                            .scaledToFit()
                            .frame(width: 130, height: 130)
                            .clipShape(Circle())
                        
                        VStack{
                            Text(user.username)
                                .font(.title)
                                .foregroundColor(.black)
                            Text(user.country)
                                .font(.title3)
                                .foregroundColor(.black)
                        }
                    }
                }
                
                Text("İlanları")
                    .font(.headline.bold())
                    .padding()
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.blue.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                Divider()
            }
            LazyVGrid(columns: gridItem) {
                ForEach(userPosts, id: \.id) { post in
                    NavigationLink(destination: FeedDetailView(post: post)) {
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                            .overlay {
                                StoredImage(id: post.mediaUrl, placeholder: "photo")
                                    .scaledToFill()
                            }
                            .clipped()
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(post.caption)
                }
            }
        }
        .background(gradient.opacity(0.2))
        .navigationTitle("Profil")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar{
            if user.uid != Auth.auth().currentUser?.uid, !sessionStore.isBlocked(user.uid) {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: ChatView(user: user)) {
                        Image(systemName: "arrow.up.message")
                            .imageScale(.large)
                    }
                }
            }
        }
        .safetyActions(userId: user.uid)
        .onAppear{
            loadUserPosts()
        }
    }
    private func loadUserPosts() {
        PostService.loadUserPosts(userId: user.uid) { posts in
            DispatchQueue.main.async {
                self.userPosts = posts
            }
        }
        
    }
}

