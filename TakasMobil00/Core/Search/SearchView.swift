//
//  SearchView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//

import SwiftUI
import SDWebImageSwiftUI

struct SearchView: View {
    private enum Scope: String, CaseIterable, Identifiable {
        case listings = "İlanlar"
        case users = "Kullanıcılar"
        var id: String { rawValue }
    }

    var gardient: LinearGradient{
        return LinearGradient(gradient: Gradient(colors: [Color.gray, Color.blue, Color.white, Color.green]), startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    @StateObject private var users = SearchService()
    @StateObject private var listings = ProfileService()
    @State private var scope = Scope.listings
    @State private var filter = ListingFilter()

    private let cities = TemelVeriler().ilAdlari

    private var filteredPosts: [PostModel] {
        listings.updatedPosts.filter(filter.matches)
    }

    private var filteredUsers: [User] {
        let text = filter.text.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return users.allUser }
        return users.allUser.filter { $0.username.localizedCaseInsensitiveContains(text) }
    }

    var body: some View {
        NavigationStack {
            VStack {
                Picker("Arama türü", selection: $scope) {
                    ForEach(Scope.allCases) { scope in
                        Text(scope.rawValue).tag(scope)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                switch scope {
                case .listings:
                    filterBar
                    listingResults
                case .users:
                    userResults
                }
            }
            .searchable(text: $filter.text, prompt: "Ara...")
            .background(gardient.opacity(0.5).blur(radius: 10).ignoresSafeArea(.all))
            .navigationTitle("Ara")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                listings.loadAllPosts()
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

    private var listingResults: some View {
        List {
            if filteredPosts.isEmpty {
                Text("Uygun ilan bulunamadı.")
                    .foregroundColor(.gray)
            }
            ForEach(filteredPosts, id: \.postId) { post in
                NavigationLink(destination: FeedDetailView(post: post)) {
                    ListingRow(caption: post.caption, mediaUrl: post.mediaUrl)
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var userResults: some View {
        List(filteredUsers, id: \.uid) { user in
            NavigationLink(destination: ProfileView(user: user)) {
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
                        Text(user.country)
                            .font(.footnote)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
    }
}
