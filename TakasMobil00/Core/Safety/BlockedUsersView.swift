//
//  BlockedUsersView.swift
//  TakasMobil00
//

import SwiftUI

struct BlockedUsersView: View {
    @EnvironmentObject var sessionStore: SessionStore
    @State private var names: [String: String] = [:]
    @State private var showAlert = false

    var body: some View {
        List {
            if sessionStore.blockedUserIds.isEmpty {
                Text("Engellediğin kullanıcı yok.")
                    .foregroundColor(.gray)
            }
            ForEach(sessionStore.blockedUserIds.sorted(), id: \.self) { userId in
                HStack {
                    Text(names[userId] ?? "Kullanıcı")
                    Spacer()
                    Button("Engeli Kaldır") { unblock(userId) }
                        .buttonStyle(.bordered)
                }
                .onAppear { loadName(userId) }
            }
        }
        .navigationTitle("Engellenenler")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Engel kaldırılamadı. Lütfen tekrar dene.", isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        }
    }

    private func loadName(_ userId: String) {
        guard names[userId] == nil else { return }
        AuthService.userData(userId: userId) { result in
            if case .success(let user) = result {
                names[userId] = user.username
            }
        }
    }

    private func unblock(_ userId: String) {
        guard let myId = sessionStore.session?.uid else { return }
        Task { @MainActor in
            do {
                try await SafetyService.unblock(userId, by: myId)
            } catch {
                showAlert = true
            }
        }
    }
}
