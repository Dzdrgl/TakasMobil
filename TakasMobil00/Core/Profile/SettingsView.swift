//
//  SettingsView.swift
//  TakasMobil00
//

import SwiftUI
import FirebaseAuth

struct SettingsView: View {
    @State private var showAlert = false
    @State private var alertMessage = ""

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
                    Text(email).foregroundColor(.gray)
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
                    Text(version).foregroundColor(.gray)
                }
            }
        }
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.inline)
        .alert(alertMessage, isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        }
    }

    private func sendPasswordReset() {
        Auth.auth().sendPasswordReset(withEmail: email) { error in
            alertMessage = error.map(AuthService.message(for:)) ?? "Bağlantı \(email) adresine gönderildi."
            showAlert = true
        }
    }
}
