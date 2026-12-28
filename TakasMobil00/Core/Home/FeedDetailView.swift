//
//  FeedDetailView.swift
//  TakasMobil00
//

import SwiftUI

struct FeedDetailView: View {
    @EnvironmentObject var sessionStore: SessionStore
    @State private var post: PostModel
    @State private var user: User?
    @State private var showingOffer = false
    @State private var showingEditor = false
    @State private var offerSent = false
    @State private var showSent = false

    init(post: PostModel) {
        _post = State(initialValue: post)
    }

    private var isOwnPost: Bool { post.ownerId == sessionStore.session?.uid }

    var body: some View {
        ScrollView {
            ListingContent(
                caption: post.caption,
                description: post.description,
                photos: post.photoIds.map(ListingPhoto.init(stored:)),
                category: post.listingCategory,
                wantedCategories: post.wantedListingCategories,
                city: post.geoLocation,
                date: Date(timeIntervalSince1970: post.date)
            ) {
                ownerRow
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("İlan Detayı")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isOwnPost {
                ToolbarItem(placement: .topBarTrailing) {
                    FavoriteButton(post: post)
                }
            }
        }
        .safetyActions(userId: post.ownerId, postId: post.postId)
        .safeAreaInset(edge: .bottom) { actionBar }
        .sheet(isPresented: $showingOffer, onDismiss: {
            // Uyarı ancak sayfa tamamen kapandıktan sonra gösterilebilir.
            showSent = offerSent
            offerSent = false
        }) {
            SendOfferView(requestedPost: post) { offerSent = true }
        }
        .sheet(isPresented: $showingEditor) {
            EditListingView(post: post) { post = $0 }
        }
        .alert("Teklifin gönderildi", isPresented: $showSent) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text("Yanıtı Profil > Takas Teklifleri bölümünde görebilirsin.")
        }
        .onAppear {
            AuthService.userData(userId: post.ownerId) { result in
                if case .success(let user) = result { self.user = user }
            }
        }
    }

    @ViewBuilder
    private var ownerRow: some View {
        if let user = user {
            NavigationLink {
                ProfileView(user: user)
            } label: {
                HStack {
                    ListingOwnerRow(user: user)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.bold())
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            Text(post.username)
                .font(.headline)
        }
    }

    @ViewBuilder
    private var actionBar: some View {
        if post.isTraded == true {
            Label("Bu ilan takas edildi", systemImage: "checkmark.circle.fill")
                .font(.headline)
                .foregroundStyle(.green)
                .frame(maxWidth: .infinity)
                .padding()
                .background(.bar)
        } else if isOwnPost {
            Button {
                showingEditor = true
            } label: {
                PrimaryButtonLabel(title: "İlanı Düzenle")
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(.bar)
        } else if let user = user, !sessionStore.isBlocked(post.ownerId) {
            HStack(spacing: 12) {
                NavigationLink {
                    ChatView(user: user, post: post)
                } label: {
                    PrimaryButtonLabel(title: "Mesaj Gönder")
                }
                .buttonStyle(.bordered)
                Button {
                    showingOffer = true
                } label: {
                    PrimaryButtonLabel(title: "Takas Teklifi Ver")
                }
                .buttonStyle(.borderedProminent)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(.bar)
        }
    }
}

private struct FavoriteButton: View {
    @StateObject private var service: PostCardService

    init(post: PostModel) {
        _service = StateObject(wrappedValue: PostCardService(post: post))
    }

    var body: some View {
        Button {
            service.isLiked ? service.unlike() : service.like()
        } label: {
            Image(systemName: service.isLiked ? "heart.fill" : "heart")
                .foregroundStyle(service.isLiked ? Color.red : Color.primary)
        }
        .accessibilityLabel(service.isLiked ? "Favorilerden çıkar" : "Favorilere ekle")
    }
}
