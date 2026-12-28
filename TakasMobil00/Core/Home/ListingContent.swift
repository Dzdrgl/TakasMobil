//
//  ListingContent.swift
//  TakasMobil00
//

import SwiftUI

/// İlan detayı ve önizlemede aynı görünen içerik: başlık, fotoğraflar, paylaşan kişi, bilgiler.
struct ListingContent<Owner: View>: View {
    let caption: String
    let description: String
    let photos: [ListingPhoto]
    let category: ListingCategory?
    let wantedCategories: [ListingCategory]
    let city: String
    let date: Date
    @ViewBuilder let owner: Owner

    var body: some View {
        VStack(spacing: 16) {
            Text(caption)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal)

            photoPager

            owner
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal)

            details
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal)
        }
        .padding(.vertical)
    }

    private var photoPager: some View {
        TabView {
            ForEach(photos) { photo in
                ListingPhotoImage(photo: photo)
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: photos.count > 1 ? .always : .never))
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        .aspectRatio(1, contentMode: .fit)
        .background(Color(.secondarySystemBackground))
        .accessibilityLabel("İlan fotoğrafları")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("İlan Bilgileri")
                .font(.headline)
            if !description.isEmpty {
                Text(description)
            }
            Divider()
            if let category = category {
                row("Kategori", category.title, symbol: category.symbol)
            }
            row("Karşılığında", wantedCategories.isEmpty ? "Tekliflere açık" : wantedCategories.map(\.title).joined(separator: ", "), symbol: "arrow.left.arrow.right")
            row("Konum", city, symbol: "mappin.and.ellipse")
            row("Yayınlanma", date.timeAgo(), symbol: "clock")
        }
    }

    private func row(_ title: String, _ value: String, symbol: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Label(title, systemImage: symbol)
                .foregroundStyle(.secondary)
            Spacer(minLength: 16)
            Text(value)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}

struct ListingOwnerRow: View {
    let user: User

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(user: user, size: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(user.username)
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                EmailBadge(isVerified: user.emailVerified == true)
            }
        }
    }
}

struct EmailBadge: View {
    let isVerified: Bool

    var body: some View {
        Label(isVerified ? "E-posta onaylı" : "E-posta onaylanmadı",
              systemImage: isVerified ? "checkmark.seal.fill" : "xmark.seal")
            .font(.footnote)
            .foregroundStyle(isVerified ? Color.green : Color.secondary)
    }
}
