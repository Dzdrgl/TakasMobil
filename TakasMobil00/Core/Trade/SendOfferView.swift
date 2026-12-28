//
//  SendOfferView.swift
//  TakasMobil00
//

import SwiftUI
import FirebaseAuth
import SDWebImageSwiftUI

/// Kullanıcının, seçtiği kendi ilanını karşı ilana karşılık teklif ettiği ekran.
struct SendOfferView: View {
    @Environment(\.dismiss) var dismiss
    let requestedPost: PostModel

    @State private var myPosts: [PostModel] = []
    @State private var selectedPostId: String?
    @State private var isLoading = true
    @State private var isSending = false
    @State private var showAlert = false
    @State private var error = ""

    var body: some View {
        NavigationStack {
            List {
                Section("İstediğin ilan") {
                    ListingRow(caption: requestedPost.caption, mediaUrl: requestedPost.mediaUrl)
                }
                Section("Karşılığında vereceğin ilan") {
                    if isLoading {
                        ProgressView()
                    } else if myPosts.isEmpty {
                        Text("Teklif edebileceğin bir ilanın yok. Önce ilan yayınla.")
                            .foregroundColor(.gray)
                    }
                    ForEach(myPosts, id: \.postId) { post in
                        Button {
                            selectedPostId = post.postId
                        } label: {
                            HStack {
                                ListingRow(caption: post.caption, mediaUrl: post.mediaUrl)
                                Spacer()
                                if selectedPostId == post.postId {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                }
                            }
                        }
                        .foregroundColor(.primary)
                    }
                }
            }
            .navigationTitle("Takas Teklifi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Gönder") { send() }
                        .disabled(selectedPostId == nil || isSending)
                }
            }
            .alert("Hata", isPresented: $showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(error)
            }
        }
        .onAppear(perform: loadMyPosts)
    }

    private func loadMyPosts() {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        PostService.loadUserPosts(userId: userId) { posts in
            myPosts = posts.filter { $0.isTraded != true }
            isLoading = false
        }
    }

    private func send() {
        guard let offered = myPosts.first(where: { $0.postId == selectedPostId }) else { return }
        isSending = true
        TradeService.sendOffer(offered: offered, requested: requestedPost, onSuccess: {
            dismiss()
        }, onError: { message in
            isSending = false
            error = message
            showAlert = true
        })
    }
}

struct ListingRow: View {
    let caption: String
    let mediaUrl: String

    var body: some View {
        HStack {
            WebImage(url: URL(string: mediaUrl))
                .resizable()
                .placeholder(Image(systemName: "photo"))
                .scaledToFill()
                .frame(width: 50, height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(caption)
                .fontWeight(.semibold)
        }
    }
}
