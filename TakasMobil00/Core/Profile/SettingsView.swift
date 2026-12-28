//
//  SettingsView.swift
//  TakasMobil00
//

import SwiftUI
import FirebaseAuth

struct SettingsView: View {
    @EnvironmentObject var sessionStore: SessionStore
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var confirmingDelete = false
    @State private var password = ""
    @State private var isDeleting = false

    private var email: String { Auth.auth().currentUser?.email ?? "" }
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
    }

    var body: some View {
        List {
            Section("Hesap") {
                HStack {
                    Text("E-Posta")
                    Spacer()
                    Text(email).foregroundStyle(.gray)
                }
                if let user = sessionStore.session {
                    EmailBadge(isVerified: user.emailVerified == true)
                    if user.emailVerified != true {
                        Button("Onay e-postası gönder") { sendVerification() }
                    }
                }
                Button("Şifre sıfırlama bağlantısı gönder") { sendPasswordReset() }
                    .disabled(email.isEmpty)
            }
            Section("Gizlilik") {
                NavigationLink("Engellenen kullanıcılar") {
                    BlockedUsersView()
                }
            }
            Section("Uygulama") {
                HStack {
                    Text("Sürüm")
                    Spacer()
                    Text(version).foregroundStyle(.gray)
                }
            }
            Section {
                Button("Hesabımı Sil", role: .destructive) { confirmingDelete = true }
            }
        }
        .disabled(isDeleting)
        .overlay {
            if isDeleting {
                ProgressView("Hesabın siliniyor...")
                    .padding()
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .navigationBarBackButtonHidden(isDeleting)
        .alert("Hesabın silinsin mi?", isPresented: $confirmingDelete) {
            SecureField("Şifre", text: $password)
            Button("Kalıcı Olarak Sil", role: .destructive) { deleteAccount() }
            Button("Vazgeç", role: .cancel) { password = "" }
        } message: {
            Text("Profilin, ilanların, fotoğrafların ve gönderdiğin mesajlar silinir. Bu işlem geri alınamaz. Onaylamak için şifreni gir.")
        }
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.inline)
        .alert(alertMessage, isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        }
    }

    private func deleteAccount() {
        let enteredPassword = password
        password = ""
        isDeleting = true
        Task { @MainActor in
            do {
                // Başarılı olunca oturum kapanır ve giriş ekranı açılır.
                try await AccountService.deleteAccount(password: enteredPassword)
            } catch {
                alertMessage = AuthService.message(for: error)
                showAlert = true
            }
            isDeleting = false
        }
    }

    private func sendVerification() {
        Task { @MainActor in
            do {
                try await AuthService.sendEmailVerification()
                alertMessage = "Onay bağlantısı \(email) adresine gönderildi. Gelen kutunda yoksa spam klasörüne bak."
            } catch {
                alertMessage = AuthService.message(for: error)
            }
            showAlert = true
        }
    }

    private func sendPasswordReset() {
        Auth.auth().sendPasswordReset(withEmail: email) { error in
            alertMessage = error.map(AuthService.message(for:)) ?? "Bağlantı \(email) adresine gönderildi."
            showAlert = true
        }
    }
}
