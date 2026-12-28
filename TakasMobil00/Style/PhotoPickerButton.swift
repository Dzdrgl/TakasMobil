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
}

/// Sistem fotoğraf seçicisini açar. Fotoğraf arşivine erişim izni gerektirmez.
struct PhotoPickerButton<Content: View>: View {
    @Binding var photo: PickedPhoto?
    private let content: Content

    @State private var item: PhotosPickerItem?
    @State private var showAlert = false

    init(photo: Binding<PickedPhoto?>, @ViewBuilder content: () -> Content) {
        _photo = photo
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
        Task { @MainActor in
            guard let original = try? await item.loadTransferable(type: Data.self),
                  let data = await Task.detached(operation: { original.compressedForUpload() }).value,
                  let image = UIImage(data: data) else {
                showAlert = true
                return
            }
            photo = PickedPhoto(data: data, image: image)
        }
    }
}
