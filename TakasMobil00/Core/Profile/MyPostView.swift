//
//  MyPostView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//
import SwiftUI
import FirebaseAuth

struct MyPostView: View {
    
    @State private var posts: [PostModel] = []
    @State private var isLoading = true
    @State private var postToDelete: PostModel?
    @State private var postToEdit: PostModel?
    @State private var showDeleteAlert = false
    @State private var showErrorAlert = false
    @State private var error = ""
    
    var gradient: LinearGradient{
        return LinearGradient(gradient: Gradient(colors: [Color.blue, Color.gray, Color.blue]), startPoint: .top, endPoint: .bottom)
    }
    
    var body: some View {
        // swipeActions yalnızca List satırlarında çalışır.
        List {
            if isLoading {
                ProgressView()
            } else if posts.isEmpty {
                Text("Henüz ilanın yok.")
                    .foregroundStyle(.gray)
            }
            ForEach(posts, id: \.postId) { post in
                NavigationLink {
                    FeedDetailView(post: post)
                } label: {
                    HStack {
                        ListingRow(caption: post.caption, mediaUrl: post.mediaUrl)
                        Spacer()
                        if post.isTraded == true {
                            Text("Takas edildi")
                                .font(.footnote.bold())
                                .foregroundStyle(.green)
                        } else {
                            Button("Düzenle") { postToEdit = post }
                                .buttonStyle(.bordered)
                                .font(.footnote)
                        }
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
        .sheet(item: $postToEdit) { post in
            EditListingView(post: post) { updated in
                if let index = posts.firstIndex(where: { $0.postId == updated.postId }) {
                    posts[index] = updated
                }
            }
        }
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
        .task { await loadUserPosts() }
    }
    private func loadUserPosts() async {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        do {
            posts = try await PostService.userPosts(userId: userId).sorted { $0.date > $1.date }
        } catch {
            self.error = "İlanların yüklenemedi."
            showErrorAlert = true
        }
        isLoading = false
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

