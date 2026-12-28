//
//  SignUpView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.
//

import SwiftUI
import FirebaseAuth

struct SignUpView: View {
    @EnvironmentObject var sessionStore: SessionStore
    let backGroundGradient = LinearGradient(gradient: Gradient(colors: [Color.blue, Color.green]), startPoint: .topLeading, endPoint: .bottomTrailing)
    let temelVeriler = TemelVeriler()
    
    @State private var isSaving = false
    @State private var showingAlert = false
    @State private var error:String = ""
    
    @State private var username: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var country: String = ""
    
    @State private var photo: PickedPhoto?
    
    func errorCheck() -> String? {
        if username.trimmingCharacters(in: .whitespaces).isEmpty || password.trimmingCharacters (in: .whitespaces).isEmpty || email.trimmingCharacters (in: .whitespaces).isEmpty || photo == nil {
            
            return "Lütfen fotoğraf dahil tüm alanları doldurunuz."
        }
        if country.isEmpty {
            return "Lütfen şehrini seç."
        }
        return nil
    }
    
    func signUp(){
        if let error = errorCheck() {
            self.error = error
            self.showingAlert = true
            return
        }
        guard let photo = photo else { return }
        
        isSaving = true
        AuthService.signUp(username: username.trimmingCharacters(in: .whitespaces), email: email.trimmingCharacters(in: .whitespaces), password: password, country: country, imageData: photo.data, onSuccess: { user in
            // Oturum zaten açık; ContentView ana ekrana geçer.
            sessionStore.session = user
        })
            {
            (errorMessage) in
            isSaving = false
            self.error = errorMessage
            self.showingAlert = true
            return
        }
    }
    
    var body: some View {
        VStack {
            Text("Takas ")
                .font(.system(size: 48, weight: .heavy, design: .rounded))
                .shadow(color: Color.blue, radius: 5, x: 4, y: 4)
                .foregroundStyle(.white.opacity(0.8))

            PhotoPickerButton(photo: $photo, maxSide: 400) {
                Group {
                    if let photo = photo {
                        Image(uiImage: photo.image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "person.circle")
                            .resizable()
                            .foregroundStyle(.black)
                    }
                }
                .frame(width: 100, height: 100)
                .clipShape(Circle())
                .padding()
            }
            .accessibilityLabel("Profil fotoğrafı seç")
            Group{
                TextField("\(Image(systemName: "person")) Kullanıcı Adı", text: $username)
                TextField("\(Image(systemName: "envelope")) E-Posta", text: $email)
                SecureField("\(Image(systemName: "lock"))  Şifre ", text: $password)
                Picker("Şehir seçin", selection: $country) {
                    Text("Şehir seçin").tag("")
                    ForEach(temelVeriler.ilAdlari, id: \.self) { result in
                        Text(result)
                    }
                }
                .pickerStyle(.menu)
            }
            .blendMode(.colorBurn)
            .textFieldStyle(MyTextFieldStyle())
            .textInputAutocapitalization(.never)
            .padding(.init(top: 5, leading: 30, bottom: 5, trailing: 30))
    
            Button(action: {
                signUp()
            }){
                Text(isSaving ? "Kaydediliyor..." : "Kayıt Ol")
                    .foregroundStyle(.white)
                    .padding()
                    .frame(width: 160, height: 60, alignment: .center)
                    .background(.blue)
                    .font(.title2)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(isSaving)
            .alert("Hata", isPresented: $showingAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(error)
            }
            .padding()
            
            Spacer()
        }
        .background(backGroundGradient.ignoresSafeArea())
    }
}

#Preview {
    SignUpView()
        .environmentObject(SessionStore())
}
