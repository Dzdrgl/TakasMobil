//
//  ListingPhotosEditor.swift
//  TakasMobil00
//

import SwiftUI
import PhotosUI
import AVFoundation

struct ListingPhotosEditor: View {
    @Binding var photos: [ListingPhoto]

    @State private var items: [PhotosPickerItem] = []
    @State private var isLoading = false
    @State private var showCamera = false
    @State private var showCameraDenied = false
    @State private var showLoadError = false

    private var remaining: Int { ListingDraft.maxPhotos - photos.count }

    var body: some View {
        VStack(spacing: 12) {
            if photos.isEmpty {
                emptyState
            } else {
                thumbnails
            }
            if remaining > 0 {
                HStack(spacing: 12) {
                    if CameraPicker.isAvailable {
                        Button(action: openCamera) {
                            sourceLabel("Fotoğraf Çek", symbol: "camera.fill")
                        }
                    }
                    PhotosPicker(selection: $items, maxSelectionCount: remaining, matching: .images) {
                        sourceLabel("Galeriden Seç", symbol: "photo.on.rectangle")
                    }
                }
                .buttonStyle(.plain)
                .disabled(isLoading)
            }
        }
        .onChange(of: items) { newItems in
            guard !newItems.isEmpty else { return }
            items = []
            load(newItems)
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(onCapture: add)
                .ignoresSafeArea()
        }
        .alert("Kamera izni kapalı", isPresented: $showCameraDenied) {
            Button("Ayarları Aç") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("Fotoğraf çekmek için Ayarlar'dan Takas'a kamera izni ver.")
        }
        .alert("Fotoğraf açılamadı. Lütfen başka bir fotoğraf dene.", isPresented: $showLoadError) {
            Button("Tamam", role: .cancel) { }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            if isLoading {
                ProgressView()
            } else {
                Image(systemName: "photo.badge.plus")
                    .font(.system(size: 36))
                    .foregroundStyle(.blue)
                Text("En fazla \(ListingDraft.maxPhotos) fotoğraf ekle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 150)
        .background {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.blue.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [6]))
        }
    }

    private var thumbnails: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(photos) { photo in
                    ListingPhotoImage(photo: photo)
                        .scaledToFill()
                        .frame(width: 104, height: 104)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(alignment: .bottomLeading) {
                            if photo.id == photos.first?.id {
                                Text("Kapak")
                                    .font(.caption2.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(.black.opacity(0.6), in: Capsule())
                                    .padding(6)
                            }
                        }
                        .overlay(alignment: .topTrailing) {
                            Button {
                                photos.removeAll { $0.id == photo.id }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title3)
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.white, .black.opacity(0.6))
                                    .padding(4)
                            }
                            .accessibilityLabel("Fotoğrafı kaldır")
                        }
                        .contextMenu {
                            if photo.id != photos.first?.id {
                                Button {
                                    makeCover(photo)
                                } label: {
                                    Label("Kapak Yap", systemImage: "star")
                                }
                            }
                        }
                }
                if isLoading {
                    ProgressView()
                        .frame(width: 104, height: 104)
                }
            }
        }
    }

    private func sourceLabel(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.blue)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }

    private func makeCover(_ photo: ListingPhoto) {
        photos.removeAll { $0.id == photo.id }
        photos.insert(photo, at: 0)
    }

    private func openCamera() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted: showCameraDenied = true
        default: showCamera = true
        }
    }

    private func add(_ image: UIImage) {
        isLoading = true
        Task { @MainActor in
            append(await PickedPhoto.make(from: image, maxSide: PickedPhoto.listingSide))
            isLoading = false
        }
    }

    private func load(_ newItems: [PhotosPickerItem]) {
        isLoading = true
        Task { @MainActor in
            for item in newItems {
                let data = try? await item.loadTransferable(type: Data.self)
                append(await PickedPhoto.make(from: data, maxSide: PickedPhoto.listingSide))
            }
            isLoading = false
        }
    }

    private func append(_ photo: PickedPhoto?) {
        guard let photo = photo else {
            showLoadError = true
            return
        }
        guard remaining > 0 else { return }
        photos.append(ListingPhoto(picked: photo))
    }
}

/// Yüklenmiş veya henüz seçilmiş ilan fotoğrafı.
struct ListingPhotoImage: View {
    let photo: ListingPhoto

    var body: some View {
        switch photo.source {
        case .stored(let id):
            StoredImage(id: id)
        case .picked(let picked):
            Image(uiImage: picked.image)
                .resizable()
        }
    }
}
