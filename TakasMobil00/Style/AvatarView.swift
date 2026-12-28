//
//  AvatarView.swift
//  TakasMobil00
//

import SwiftUI

/// Profil fotoğrafı; fotoğraf yoksa adın baş harfleri.
struct AvatarView: View {
    let name: String
    let imageId: String
    let size: CGFloat

    var body: some View {
        Group {
            if imageId.isEmpty {
                Circle()
                    .fill(Color.blue.opacity(0.15))
                    .overlay {
                        Text(PersonName.initials(of: name))
                            .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
                            .foregroundStyle(.blue)
                    }
            } else {
                StoredImage(id: imageId, placeholder: "person.crop.circle.fill")
                    .scaledToFill()
                    .foregroundStyle(.gray)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

extension AvatarView {
    init(user: User, size: CGFloat) {
        self.init(name: user.username, imageId: user.profileImageUrl, size: size)
    }
}
