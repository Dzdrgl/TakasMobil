//
//  FeedStore.swift
//  TakasMobil00
//

import Foundation
import Combine
import FirebaseFirestore

/// Ana sayfadaki ilanları en yeniden başlayarak sayfa sayfa yükler.
@MainActor
final class FeedStore: ObservableObject {
    @Published private(set) var posts: [PostModel] = []
    @Published private(set) var hasMore = true
    @Published private(set) var errorMessage: String?

    private var cursor: DocumentSnapshot?
    private var isLoading = false
    private var loadedAt: Date?

    /// Son yüklemeden sonra ilanlar değiştiyse veya 5 dakika geçtiyse yeniler.
    func refreshIfNeeded() async {
        if let loadedAt = loadedAt, loadedAt > PostService.lastChange, Date().timeIntervalSince(loadedAt) < 300 { return }
        await refresh()
    }

    func refresh() async {
        await load(from: nil, replacing: true)
    }

    func loadMore() async {
        guard hasMore, let cursor = cursor else { return }
        await load(from: cursor, replacing: false)
    }

    private func load(from start: DocumentSnapshot?, replacing: Bool) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        let startedAt = Date()
        var next = start
        var loaded: [PostModel] = []
        var more = true
        do {
            // Tamamı takas edilmiş bir sayfa boş görünmesin diye en az bir ilan bulunana kadar sürer.
            while loaded.isEmpty && more {
                let page = try await PostService.feedPage(after: next)
                loaded = page.posts.filter { $0.isTraded != true }
                next = page.cursor ?? next
                more = page.hasMore
            }
            posts = replacing ? loaded : posts + loaded
            cursor = next
            hasMore = more
            errorMessage = nil
            if replacing { loadedAt = startedAt }
        } catch {
            errorMessage = "İlanlar yüklenemedi. Yenilemek için aşağı çek."
            hasMore = false
        }
    }
}
