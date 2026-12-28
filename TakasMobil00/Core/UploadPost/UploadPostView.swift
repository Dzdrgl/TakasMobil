//
//  UploadPostView.swift
//  TakasMobil00
//

import SwiftUI

struct UploadPostView: View {
    @EnvironmentObject var sessionStore: SessionStore
    /// İlan yayınlanınca ana sayfaya geçmek için.
    let onPublished: () -> Void

    @State private var draft = ListingDraft()
    @State private var showPreview = false
    @State private var confirmingClear = false

    private var city: String { sessionStore.session?.country ?? "" }

    var body: some View {
        NavigationStack {
            ListingForm(draft: $draft, city: city)
                .safeAreaInset(edge: .bottom) { previewButton }
                .navigationTitle("Yeni İlan")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Temizle") { confirmingClear = true }
                    }
                }
                .confirmationDialog("Yazdıkların silinsin mi?", isPresented: $confirmingClear, titleVisibility: .visible) {
                    Button("Temizle", role: .destructive) { draft = ListingDraft() }
                    Button("Vazgeç", role: .cancel) { }
                }
                .navigationDestination(isPresented: $showPreview) {
                    ListingPreviewView(draft: draft) {
                        showPreview = false
                        draft = ListingDraft()
                        onPublished()
                    }
                }
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private var previewButton: some View {
        VStack(spacing: 6) {
            if !draft.missingFields.isEmpty {
                Text("Eksik: " + draft.missingFields.joined(separator: ", "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Button {
                hideKeyboard()
                showPreview = true
            } label: {
                PrimaryButtonLabel(title: "Önizle")
            }
            .buttonStyle(.borderedProminent)
            .disabled(!draft.missingFields.isEmpty)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

/// İlanın yayınlanmadan önceki son hâli.
private struct ListingPreviewView: View {
    @EnvironmentObject var sessionStore: SessionStore
    let draft: ListingDraft
    let onPublished: () -> Void

    @State private var isPublishing = false
    @State private var showAlert = false
    @State private var error = ""

    var body: some View {
        ScrollView {
            ListingContent(
                caption: draft.trimmedCaption,
                description: draft.trimmedDescription,
                photos: draft.photos,
                category: draft.category,
                wantedCategories: draft.sortedWantedCategories,
                city: sessionStore.session?.country ?? "",
                date: Date()
            ) {
                if let user = sessionStore.session {
                    ListingOwnerRow(user: user)
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Önizleme")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isPublishing)
        .safeAreaInset(edge: .bottom) {
            Button(action: publish) {
                PrimaryButtonLabel(title: "Yayınla", isBusy: isPublishing)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isPublishing)
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(.bar)
        }
        .alert("İlan yayınlanamadı", isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(error)
        }
    }

    private func publish() {
        guard let owner = sessionStore.session, let category = draft.category else { return }
        isPublishing = true
        StorageService.savePost(owner: owner, caption: draft.trimmedCaption, geoLocation: owner.country, description: draft.trimmedDescription, category: category, wantedCategories: draft.sortedWantedCategories, photos: draft.pickedData, onSuccess: {
            isPublishing = false
            onPublished()
        }, onError: { message in
            isPublishing = false
            error = message
            showAlert = true
        })
    }
}
