//
//  SafetyActions.swift
//  TakasMobil00
//

import SwiftUI

extension View {
    /// Başka bir kullanıcının profil veya ilan ekranına şikâyet ve engelleme menüsü ekler.
    func safetyActions(userId: String, postId: String? = nil) -> some View {
        modifier(SafetyActions(userId: userId, postId: postId))
    }
}

private struct SafetyActions: ViewModifier {
    @EnvironmentObject var sessionStore: SessionStore
    let userId: String
    let postId: String?

    @State private var choosingReason = false
    @State private var confirmingBlock = false
    @State private var showResult = false
    @State private var result = ""

    private var isBlocked: Bool { sessionStore.isBlocked(userId) }

    func body(content: Content) -> some View {
        content
            .toolbar {
                if let myId = sessionStore.session?.uid, myId != userId {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Menu {
                            Button {
                                choosingReason = true
                            } label: {
                                Label("Şikâyet Et", systemImage: "flag")
                            }
                            if isBlocked {
                                Button {
                                    run(success: "Engel kaldırıldı.") { try await SafetyService.unblock(userId, by: myId) }
                                } label: {
                                    Label("Engeli Kaldır", systemImage: "hand.raised.slash")
                                }
                            } else {
                                Button(role: .destructive) {
                                    confirmingBlock = true
                                } label: {
                                    Label("Kullanıcıyı Engelle", systemImage: "hand.raised")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .accessibilityLabel("Diğer seçenekler")
                    }
                }
            }
            .confirmationDialog("Şikâyet nedeni", isPresented: $choosingReason, titleVisibility: .visible) {
                ForEach(ReportReason.allCases) { reason in
                    Button(reason.title) { report(reason) }
                }
                Button("Vazgeç", role: .cancel) { }
            }
            .alert("Kullanıcı engellensin mi?", isPresented: $confirmingBlock) {
                Button("Engelle", role: .destructive) { block() }
                Button("Vazgeç", role: .cancel) { }
            } message: {
                Text("İlanlarını görmezsin, birbirinize mesaj ve teklif gönderemezsiniz. Bekleyen teklifler kapatılır.")
            }
            .alert(result, isPresented: $showResult) {
                Button("Tamam", role: .cancel) { }
            }
    }

    private func report(_ reason: ReportReason) {
        guard let myId = sessionStore.session?.uid else { return }
        run(success: "Şikâyetin alındı. Teşekkürler.") {
            try await SafetyService.report(userId: userId, postId: postId, reason: reason, by: myId)
        }
    }

    private func block() {
        guard let myId = sessionStore.session?.uid else { return }
        run(success: "Kullanıcı engellendi.") {
            try await SafetyService.block(userId, by: myId)
        }
    }

    private func run(success: String, _ action: @escaping () async throws -> Void) {
        Task { @MainActor in
            do {
                try await action()
                result = success
            } catch {
                result = "İşlem tamamlanamadı. Lütfen tekrar dene."
            }
            showResult = true
        }
    }
}
