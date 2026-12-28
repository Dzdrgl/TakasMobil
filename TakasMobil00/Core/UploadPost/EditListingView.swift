//
//  EditListingView.swift
//  TakasMobil00
//

import SwiftUI

struct EditListingView: View {
    @Environment(\.dismiss) private var dismiss
    let post: PostModel
    let onSaved: (PostModel) -> Void

    @State private var draft: ListingDraft
    @State private var isSaving = false
    @State private var showAlert = false
    @State private var error = ""

    init(post: PostModel, onSaved: @escaping (PostModel) -> Void) {
        self.post = post
        self.onSaved = onSaved
        _draft = State(initialValue: ListingDraft(post: post))
    }

    var body: some View {
        NavigationStack {
            ListingForm(draft: $draft, city: post.geoLocation)
                .disabled(isSaving)
                .navigationTitle("İlanı Düzenle")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Vazgeç") { dismiss() }
                            .disabled(isSaving)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        if isSaving {
                            ProgressView()
                        } else {
                            Button("Kaydet", action: save)
                                .disabled(!draft.missingFields.isEmpty)
                        }
                    }
                }
                .alert("İlan kaydedilemedi", isPresented: $showAlert) {
                    Button("Tamam", role: .cancel) { }
                } message: {
                    Text(error)
                }
        }
        .interactiveDismissDisabled()
    }

    private func save() {
        guard let category = draft.category else { return }
        isSaving = true
        StorageService.updatePost(post, caption: draft.trimmedCaption, description: draft.trimmedDescription, category: category, wantedCategories: draft.sortedWantedCategories, photos: draft.photoSources, onSuccess: { updated in
            onSaved(updated)
            dismiss()
        }, onError: { message in
            isSaving = false
            error = message
            showAlert = true
        })
    }
}
