//
//  PhotoPickerButton.swift
//  TakasMobil00
//

import SwiftUI
import PhotosUI

struct PickedPhoto {
    /// Yüklenmeye hazır, küçültülmüş JPEG.
    let data: Data
    let image: UIImage

    static let listingSide: CGFloat = 800
    static let profileSide: CGFloat = 400

    /// Küçültme arka planda yapılır. Uzun kenar en fazla `maxSide` piksel olur.
    static func make(from data: Data?, maxSide: CGFloat) async -> PickedPhoto? {
        guard let image = data.flatMap(UIImage.init(data:)) else { return nil }
        return await make(from: image, maxSide: maxSide)
    }

    static func make(from original: UIImage, maxSide: CGFloat) async -> PickedPhoto? {
        await Task.detached {
            guard let data = original.compressedForUpload(maxSide: maxSide), let image = UIImage(data: data) else { return nil }
            return PickedPhoto(data: data, image: image)
        }.value
    }
}

/// Sistem fotoğraf seçicisini açar. Fotoğraf arşivine erişim izni gerektirmez.
struct PhotoPickerButton<Content: View>: View {
    @Binding var photo: PickedPhoto?
    /// Uzun kenarın en fazla kaç piksel olacağı.
    private let maxSide: CGFloat
    private let content: Content

    @State private var item: PhotosPickerItem?
    @State private var showAlert = false

    init(photo: Binding<PickedPhoto?>, maxSide: CGFloat, @ViewBuilder content: () -> Content) {
        _photo = photo
        self.maxSide = maxSide
        self.content = content()
    }

    var body: some View {
        PhotosPicker(selection: $item, matching: .images) {
            content
        }
        .onChange(of: item) { newItem in
            guard let newItem = newItem else { return }
            // Aynı fotoğraf yeniden seçilebilsin.
            item = nil
            load(newItem)
        }
        .alert("Fotoğraf açılamadı. Lütfen başka bir fotoğraf dene.", isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        }
    }

    private func load(_ item: PhotosPickerItem) {
        let maxSide = maxSide
        Task { @MainActor in
            let data = try? await item.loadTransferable(type: Data.self)
            guard let picked = await PickedPhoto.make(from: data, maxSide: maxSide) else {
                showAlert = true
                return
            }
            photo = picked
        }
    }
}
