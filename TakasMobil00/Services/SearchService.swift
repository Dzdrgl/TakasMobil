//
//  SearchService.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/12/23.
//

import Foundation
import Combine

@MainActor
final class SearchService: ObservableObject {
    @Published private(set) var posts: [PostModel] = []
    @Published private(set) var users: [User] = []

    private var postsLoadedAt = Date.distantPast
    private var usersLoadedAt = Date.distantPast

    /// Sekmeler arasında gezerken aynı veriyi yeniden indirmez.
    func loadPosts() async {
        guard postsLoadedAt < PostService.lastChange || Date().timeIntervalSince(postsLoadedAt) > 60 else { return }
        let startedAt = Date()
        guard let loaded = try? await PostService.everyPost() else { return }
        posts = loaded.filter { $0.isTraded != true }.sorted { $0.date > $1.date }
        postsLoadedAt = startedAt
    }

    func loadUsers() async {
        guard Date().timeIntervalSince(usersLoadedAt) > 60 else { return }
        let startedAt = Date()
        guard let snapshot = try? await AuthService.storeRoot.collection("users").getDocuments() else { return }
        users = snapshot.documents.compactMap { try? User(fromDictionary: $0.data()) }
        usersLoadedAt = startedAt
    }
}
