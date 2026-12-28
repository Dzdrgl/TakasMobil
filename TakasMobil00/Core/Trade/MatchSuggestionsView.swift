//
//  MatchSuggestionsView.swift
//  TakasMobil00
//

import SwiftUI
import FirebaseAuth

struct MatchSuggestionsView: View {
    @EnvironmentObject var sessionStore: SessionStore
    @State private var suggestions: [MatchSuggestion] = []
    @State private var isLoading = true
    @State private var error: String?

    var body: some View {
        List {
            if isLoading {
                ProgressView()
            } else if let error = error {
                Text(error)
                    .foregroundStyle(.red)
            } else if suggestions.isEmpty {
                Text("Henüz öneri yok. İlan yayınlarken karşılığında istediğin kategorileri seçersen uygun ilanları burada görürsün.")
                    .foregroundStyle(.gray)
            }
            ForEach(suggestions.filter { !sessionStore.isBlocked($0.theirs.ownerId) }) { suggestion in
                NavigationLink(destination: FeedDetailView(post: suggestion.theirs)) {
                    MatchSuggestionRow(suggestion: suggestion)
                }
            }
        }
        .navigationTitle("Eşleşme Önerileri")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        do {
            let mine = try await PostService.userPosts(userId: userId)
            let theirs = try await PostService.posts(in: ListingMatcher.wantedCategories(in: mine))
            suggestions = ListingMatcher.suggestions(for: userId, in: mine + theirs.filter { $0.ownerId != userId })
            error = nil
        } catch {
            self.error = "Öneriler yüklenemedi."
        }
        isLoading = false
    }
}

struct MatchSuggestionRow: View {
    let suggestion: MatchSuggestion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ListingRow(caption: suggestion.theirs.caption, mediaUrl: suggestion.theirs.mediaUrl)
            Text("Senin ilanın: \(suggestion.mine.caption)")
                .font(.footnote)
                .foregroundStyle(.gray)
            HStack {
                if suggestion.isMutual {
                    Label("Karşılıklı eşleşme", systemImage: "arrow.left.arrow.right")
                        .foregroundStyle(.green)
                }
                if suggestion.isSameCity {
                    Label("Aynı şehir", systemImage: "mappin.and.ellipse")
                        .foregroundStyle(.blue)
                }
            }
            .font(.footnote.bold())
        }
        .padding(.vertical, 6)
    }
}
