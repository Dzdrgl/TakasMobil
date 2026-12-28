//
//  MyPostView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//
import SwiftUI
import FirebaseAuth
import SDWebImageSwiftUI

struct MyPostView: View {
    
    @StateObject private var profileService = ProfileService()
    
    @State private var posts: [PostModel] = []
    @State private var postToDelete: PostModel?
    @State private var showDeleteAlert = false
    @State private var showErrorAlert = false
    @State private var error = ""
    
    var gradient: LinearGradient{
        return LinearGradient(gradient: Gradient(colors: [Color.blue, Color.gray, Color.blue]), startPoint: .top, endPoint: .bottom)
    }
    
    var body: some View {
        // swipeActions yalnızca List satırlarında çalışır.
        List {
            if posts.isEmpty {
                Text("Henüz ilanın yok.")
                    .foregroundColor(.gray)
            }
            ForEach(posts, id: \.postId) { post in
                HStack {
                    ListingRow(caption: post.caption, mediaUrl: post.mediaUrl)
                    Spacer()
                    if post.isTraded == true {
                        Text("Takas edildi")
                            .font(.footnote.bold())
                            .foregroundColor(.green)
                    }
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button {
                        postToDelete = post
                        showDeleteAlert = true
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                    .tint(.red)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .alert("İlan silinsin mi?", isPresented: $showDeleteAlert, presenting: postToDelete) { post in
            Button("Sil", role: .destructive) { deletePost(post: post) }
            Button("Vazgeç", role: .cancel) { }
        } message: { post in
            Text("\"\(post.caption)\" kalıcı olarak silinecek.")
        }
        .navigationTitle("İlanlarım")
        .navigationBarTitleDisplayMode(.inline)
        .background(gradient.blur(radius: 5).opacity(0.3).ignoresSafeArea(.all))
        .alert("Hata", isPresented: $showErrorAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(error)
        }
        .onAppear {
            loadUserPosts()
        }
    }
    private func loadUserPosts() {
        if let currentUser = Auth.auth().currentUser {
            PostService.loadUserPosts(userId: currentUser.uid) { posts in
                DispatchQueue.main.async {
                    self.posts = posts
                }
            }
        }
    }
    private func deletePost(post: PostModel) {
        PostService.deletePost(post: post, onSuccess: {
            posts.removeAll { $0.postId == post.postId }
        }, onError: { message in
            error = message
            showErrorAlert = true
        })
    }
}

