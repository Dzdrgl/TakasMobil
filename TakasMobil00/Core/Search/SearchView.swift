//
//  SearchView.swift
//  TakasMobil00
//

import SwiftUI

struct SearchView: View {
    @EnvironmentObject var sessionStore: SessionStore
    @StateObject private var search = SearchService()
    @State private var filter = ListingFilter()

    private let cities = TemelVeriler().ilAdlari

    private var searchText: String {
        ListingFilter.normalize(filter.text.trimmingCharacters(in: .whitespaces))
    }

    /// Kullanıcı kendisini ve kendi ilanlarını aramada görmez.
    private func isVisible(_ userId: String) -> Bool {
        userId != sessionStore.session?.uid && !sessionStore.isBlocked(userId)
    }

    private var filteredPosts: [PostModel] {
        search.posts.filter { filter.matches($0) && isVisible($0.ownerId) }
    }

    /// Kişiler yalnızca bir şey yazılınca çıkar.
    private var filteredUsers: [User] {
        guard !searchText.isEmpty else { return [] }
        return search.users.filter { isVisible($0.uid) && ListingFilter.normalize($0.username).contains(searchText) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                filterBar
                if !filteredUsers.isEmpty {
                    sectionTitle("Kişiler")
                    people
                    sectionTitle("İlanlar")
                }
                if filteredPosts.isEmpty {
                    Text("Uygun ilan bulunamadı.")
                        .foregroundStyle(.secondary)
                        .padding()
                }
                ListingGrid(posts: filteredPosts)
            }
            .scrollDismissesKeyboard(.immediately)
            .searchable(text: $filter.text, placement: .navigationBarDrawer(displayMode: .always), prompt: "İlan veya kişi ara")
            .navigationTitle("Ara")
            .navigationBarTitleDisplayMode(.inline)
            .task { await search.loadPosts() }
            .task(id: searchText.isEmpty) {
                if !searchText.isEmpty { await search.loadUsers() }
            }
        }
    }

    private var filterBar: some View {
        HStack {
            Picker("Kategori", selection: $filter.category) {
                Text("Tüm kategoriler").tag(ListingCategory?.none)
                ForEach(ListingCategory.allCases) { category in
                    Text(category.title).tag(Optional(category))
                }
            }
            Picker("Şehir", selection: $filter.city) {
                Text("Tüm şehirler").tag(String?.none)
                ForEach(cities, id: \.self) { city in
                    Text(city).tag(Optional(city))
                }
            }
        }
        .pickerStyle(.menu)
    }

    private var people: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 16) {
                ForEach(filteredUsers, id: \.uid) { user in
                    NavigationLink(destination: ProfileView(user: user)) {
                        VStack(spacing: 6) {
                            AvatarView(user: user, size: 56)
                            Text(user.username)
                                .font(.caption)
                                .lineLimit(1)
                        }
                        .frame(width: 76)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .frame(height: 86)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .padding(.top, 8)
    }
}
