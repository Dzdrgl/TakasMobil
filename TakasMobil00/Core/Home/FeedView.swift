//
//  FeedView.swift
//  TakasMobil00
//

import SwiftUI

struct FeedView: View {
    @EnvironmentObject var session: SessionStore
    @StateObject private var feed = FeedStore()

    var body: some View {
        NavigationStack {
            ScrollView {
                ListingGrid(posts: feed.posts.filter { !session.isBlocked($0.ownerId) })
                    .padding(.top, 8)
                footer
            }
            .background(Color(.systemBackground))
            .navigationTitle("Öne Çıkanlar")
            .refreshable { await feed.refresh() }
            .task { await feed.refreshIfNeeded() }
        }
    }

    // LazyVStack: gösterge yalnızca ekrana yaklaşınca sonraki sayfa istenir.
    private var footer: some View {
        LazyVStack {
            if let error = feed.errorMessage {
                Text(error)
                    .foregroundStyle(.secondary)
            } else if feed.hasMore {
                ProgressView()
                    .task(id: feed.posts.count) { await feed.loadMore() }
            } else if feed.posts.isEmpty {
                Text("Henüz ilan yok. İlk ilanı sen ver!")
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}
