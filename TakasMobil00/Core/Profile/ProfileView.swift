//
//  ProfileView.swift
//  TakasMobil00
//

import SwiftUI

/// Bir satıcının herkese açık profili: ad, güven bilgileri ve ilanları.
struct ProfileView: View {
    @EnvironmentObject var sessionStore: SessionStore
    let user: User
    @State private var posts: [PostModel] = []
    @State private var isLoading = true
    @State private var loadFailed = false

    private var activePosts: [PostModel] { posts.filter { $0.isTraded != true } }
    private var tradeCount: Int { posts.count - activePosts.count }
    private var isOtherUser: Bool { user.uid != sessionStore.session?.uid }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                AvatarView(user: user, size: 96)
                Text(user.username)
                    .font(.title2.bold())
                EmailBadge(isVerified: user.emailVerified == true)
                if tradeCount > 0 {
                    Label("\(tradeCount) takas tamamladı", systemImage: "arrow.left.arrow.right.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(.blue)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()

            Text("İlanları")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)

            if isLoading {
                ProgressView().padding()
            } else if loadFailed {
                Text("İlanlar yüklenemedi.").foregroundStyle(.secondary).padding()
            } else if activePosts.isEmpty {
                Text("Yayında ilanı yok.").foregroundStyle(.secondary).padding()
            }
            ListingGrid(posts: activePosts)
        }
        .navigationTitle("Profil")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isOtherUser, !sessionStore.isBlocked(user.uid) {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(destination: ChatView(user: user)) {
                        Image(systemName: "bubble.left")
                    }
                    .accessibilityLabel("Mesaj gönder")
                }
            }
        }
        .safetyActions(userId: user.uid)
        .task { await loadPosts() }
    }

    private func loadPosts() async {
        do {
            posts = try await PostService.userPosts(userId: user.uid).sorted { $0.date > $1.date }
            loadFailed = false
        } catch {
            loadFailed = true
        }
        isLoading = false
    }
}
