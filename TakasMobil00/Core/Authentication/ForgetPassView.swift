//
//  ForgetPassView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.
//

import SwiftUI
import FirebaseAuth

struct ForgetPassView: View {
    let backGroundGradient = LinearGradient(gradient: Gradient(colors: [Color.purple, Color.blue]), startPoint: .topLeading, endPoint: .bottomTrailing)
    let buttonBackGroundGradient = LinearGradient(gradient: Gradient(colors: [Color.teal]), startPoint: .topLeading, endPoint: .bottomTrailing)
    
    @Environment(\.dismiss) var dismiss
    @State private var ePosta = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var baglantiGonderildiMi = false
    
    var body: some View {
        VStack{
            Spacer()
            TextField("E-Posta", text: $ePosta)
                .padding()
                .font(.title)
                .foregroundColor(.white)
                .textFieldStyle(MyTextFieldStyle())
                .keyboardType(.emailAddress)
                .autocapitalization(.none)
            
            Spacer()
            Button("Bağlantı Gönder") {
                sendLink()
            }
            .padding()
            .frame(width: 260, height: 60)
            .background(buttonBackGroundGradient.blur(radius: 20))
            .font(.system(size: 26))
            .foregroundColor(.white)
            .cornerRadius(10)
            
            Spacer()
        }
        .background(backGroundGradient.ignoresSafeArea())
        .navigationTitle("Şifremi Unuttum")
        .navigationBarTitleDisplayMode(.inline)
        .alert(baglantiGonderildiMi ? "Bağlantı Gönderildi" : "Hata", isPresented: $showingAlert) {
            Button("Tamam") {
                if baglantiGonderildiMi { dismiss() }
            }
        } message: {
            Text(alertMessage)
        }
    }

    private func sendLink() {
        Auth.auth().sendPasswordReset(withEmail: ePosta.trimmingCharacters(in: .whitespaces)) { error in
            baglantiGonderildiMi = error == nil
            alertMessage = error.map(AuthService.message(for:)) ?? "E-posta adresine gönderilen bağlantıdan yeni şifreni belirleyebilirsin."
            showingAlert = true
        }
    }
}

struct ForgetPassView_Previews: PreviewProvider {
    static var previews: some View {
        ForgetPassView()
    }
}
