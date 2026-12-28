//
//  ListingForm.swift
//  TakasMobil00
//

import SwiftUI

/// Yeni ilan ve düzenleme ekranlarında ortak kullanılan alanlar.
struct ListingForm: View {
    private enum Field { case caption, description }

    @Binding var draft: ListingDraft
    let city: String

    @FocusState private var focus: Field?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                card("Fotoğraflar", detail: "\(draft.photos.count)/\(ListingDraft.maxPhotos)") {
                    ListingPhotosEditor(photos: $draft.photos)
                }
                card("Başlık", detail: "\(draft.caption.count)/\(ListingDraft.maxCaption)") {
                    TextField("Örn. Az kullanılmış akustik gitar", text: $draft.caption)
                        .focused($focus, equals: .caption)
                        .submitLabel(.next)
                        .onSubmit { focus = .description }
                        .modifier(FieldBackground())
                        .onChange(of: draft.caption) { newValue in
                            if newValue.count > ListingDraft.maxCaption {
                                draft.caption = String(newValue.prefix(ListingDraft.maxCaption))
                            }
                        }
                }
                card("Açıklama", detail: "İsteğe bağlı") {
                    TextField("Durumu, markası, varsa kusurları...", text: $draft.description, axis: .vertical)
                        .focused($focus, equals: .description)
                        .lineLimit(4...10)
                        .modifier(FieldBackground())
                }
                card("Kategori") {
                    CategoryChips(isSelected: { draft.category == $0 }, onTap: { category in
                        focus = nil
                        draft.category = category
                    })
                }
                card("Karşılığında ne istersin?", detail: "İsteğe bağlı") {
                    CategoryChips(isSelected: draft.wantedCategories.contains, onTap: { category in
                        focus = nil
                        draft.wantedCategories.formSymmetricDifference([category])
                    })
                }
                card("Konum") {
                    Label(city, systemImage: "mappin.and.ellipse")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(.systemGroupedBackground))
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Bitti") { focus = nil }
            }
        }
    }

    private func card<Content: View>(_ title: String, detail: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                if let detail = detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            content()
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}

private struct FieldBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(Color(.systemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct CategoryChips: View {
    let isSelected: (ListingCategory) -> Bool
    let onTap: (ListingCategory) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], spacing: 8) {
            ForEach(ListingCategory.allCases) { category in
                let selected = isSelected(category)
                Button {
                    onTap(category)
                } label: {
                    Label(category.title, systemImage: category.symbol)
                        .font(.subheadline.weight(selected ? .semibold : .regular))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 8)
                        .foregroundStyle(selected ? Color.white : Color.primary)
                        .background(selected ? Color.blue : Color(.systemGroupedBackground), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

/// Ekranın altında sabit duran ana düğme.
struct PrimaryButtonLabel: View {
    let title: String
    var isBusy = false

    var body: some View {
        ZStack {
            Text(title).opacity(isBusy ? 0 : 1)
            if isBusy {
                ProgressView().tint(.white)
            }
        }
        .font(.headline)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }
}
