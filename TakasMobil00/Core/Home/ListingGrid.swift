//
//  ListingGrid.swift
//  TakasMobil00
//

import SwiftUI

/// Ana sayfa, arama ve profildeki iki sütunlu ilan listesi.
struct ListingGrid: View {
    let posts: [PostModel]

    private let columns = [
        GridItem(.flexible(), spacing: 12, alignment: .top),
        GridItem(.flexible(), spacing: 12, alignment: .top)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(posts) { post in
                NavigationLink {
                    FeedDetailView(post: post)
                } label: {
                    ListingCard(post: post)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
    }
}

private struct ListingCard: View {
    let post: PostModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Color(.secondarySystemBackground)
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    StoredImage(id: post.mediaUrl)
                        .scaledToFill()
                        .foregroundStyle(.gray.opacity(0.4))
                }
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(alignment: .topLeading) {
                    if post.isTraded == true {
                        Text("Takas edildi")
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.green, in: Capsule())
                            .padding(8)
                    }
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(post.caption)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                if !post.description.isEmpty {
                    Text(post.description)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 4)
        }
        .contentShape(Rectangle())
    }
}
