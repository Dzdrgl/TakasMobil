//
//  FavoritesView.swift
//  TakasMobil00
//

import SwiftUI
import FirebaseAuth

struct FavoritesView: View {
    @EnvironmentObject var sessionStore: SessionStore
    @State private var posts: [PostModel] = []
    @State private var isLoading = true
    @State private var error: String?

    var body: some View {
        List {
            if isLoading {
                ProgressView()
            } else if let error = error {
                Text(error)
                    .foregroundStyle(.red)
            } else if posts.isEmpty {
                Text("Henüz favori ilanın yok.")
                    .foregroundStyle(.gray)
            }
            ForEach(posts.filter { !sessionStore.isBlocked($0.ownerId) }, id: \.postId) { post in
                NavigationLink(destination: FeedDetailView(post: post)) {
                    ListingRow(caption: post.caption, mediaUrl: post.mediaUrl)
                }
            }
        }
        .navigationTitle("Favoriler")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        do {
            posts = try await PostService.likedPosts(userId: userId)
                .filter { $0.isTraded != true }
                .sorted { $0.date > $1.date }
            error = nil
        } catch {
            self.error = "Favoriler yüklenemedi."
        }
        isLoading = false
    }
}
