//
//  SendOfferView.swift
//  TakasMobil00
//

import SwiftUI
import FirebaseAuth

/// Kullanıcının, seçtiği kendi ilanını karşı ilana karşılık teklif ettiği ekran.
struct SendOfferView: View {
    @Environment(\.dismiss) var dismiss
    let requestedPost: PostModel
    let onSent: () -> Void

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
                            .foregroundStyle(.gray)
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
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                        .foregroundStyle(.primary)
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
        .task { await loadMyPosts() }
    }

    private func loadMyPosts() async {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        do {
            myPosts = try await PostService.userPosts(userId: userId).filter { $0.isTraded != true }
        } catch {
            self.error = "İlanların yüklenemedi."
            showAlert = true
        }
        isLoading = false
    }

    private func send() {
        guard let offered = myPosts.first(where: { $0.postId == selectedPostId }) else { return }
        isSending = true
        TradeService.sendOffer(offered: offered, requested: requestedPost, onSuccess: {
            dismiss()
            onSent()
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
            StoredImage(id: mediaUrl, placeholder: "photo")
                .scaledToFill()
                .frame(width: 50, height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(caption)
                .fontWeight(.semibold)
        }
    }
}
