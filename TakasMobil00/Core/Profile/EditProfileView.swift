//
//  EditProfileView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/12/23.
//

import SwiftUI
import SDWebImageSwiftUI

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var sessionStore: SessionStore
    private let cities = TemelVeriler().ilAdlari

    @State private var username: String = ""
    @State private var country: String = ""
    @State private var pickedImage: Image?
    @State private var imageData = Data()
    @State private var showingImagePicker = false
    @State private var didLoad = false
    @State private var isSaving = false
    @State private var showAlert = false
    @State private var error = ""

    var body: some View {
        VStack(spacing: 16) {
            Button {
                showingImagePicker = true
            } label: {
                profileImage
                    .frame(width: 130, height: 130)
                    .clipShape(Circle())
            }
            EditProfileRowView(title: "Kullanıcı adı", placeholder: "Kullanıcı adı girin..", text: $username)
            Picker("Şehir seçin", selection: $country) {
                // Kayıtlı değer listede yoksa da seçili görünsün.
                if !cities.contains(country) {
                    Text(country.isEmpty ? "Şehir seçin" : country).tag(country)
                }
                ForEach(cities, id: \.self) { city in
                    Text(city).tag(city)
                }
            }
            .pickerStyle(.menu)
            if isSaving {
                ProgressView()
            }
            Spacer()
        }
        .padding()
        .navigationTitle("Profili Düzenle")
        .navigationBarBackButtonHidden(true)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("İptal") { dismiss() }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Uygula") { save() }
                    .disabled(isSaving)
            }
        }
        .sheet(isPresented: $showingImagePicker) {
            ImagePicker(pickedImage: Binding(get: {
                pickedImage ?? Image(systemName: "person")
            }, set: { newValue in
                pickedImage = newValue
            }), showImagePicker: $showingImagePicker, imageData: $imageData)
        }
        .alert("Hata", isPresented: $showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(error)
        }
        .onAppear(perform: loadCurrentValues)
    }

    @ViewBuilder
    private var profileImage: some View {
        if let pickedImage = pickedImage {
            pickedImage
                .resizable()
                .scaledToFill()
        } else {
            WebImage(url: URL(string: sessionStore.session?.profileImageUrl ?? ""))
                .resizable()
                .placeholder(Image(systemName: "person"))
                .scaledToFill()
        }
    }

    private func loadCurrentValues() {
        guard !didLoad, let user = sessionStore.session else { return }
        didLoad = true
        username = user.username
        country = user.country
    }

    private func save() {
        guard let user = sessionStore.session else { return }
        let newUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !newUsername.isEmpty else {
            error = "Kullanıcı adı boş olamaz."
            showAlert = true
            return
        }
        isSaving = true
        StorageService.editProfile(userId: user.uid, username: newUsername, country: country, imageData: imageData.isEmpty ? nil : imageData, onSuccess: { newImageUrl in
            var updatedUser = user
            updatedUser.username = newUsername
            updatedUser.country = country
            updatedUser.profileImageUrl = newImageUrl ?? user.profileImageUrl
            sessionStore.session = updatedUser
            dismiss()
        }, onError: { message in
            isSaving = false
            error = message
            showAlert = true
        })
    }
}

struct EditProfileRowView: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var body: some View {
        HStack {
            Text(title)
                .padding(.leading, 8)
                .frame (width: 100, alignment: .leading)
            VStack {
                TextField(placeholder, text: $text)
                Divider()
            }
        }
        .font(.subheadline)
        .frame(height: 35)
    }
}
struct EditProfileView_Previews: PreviewProvider {
    static var previews: some View {
        EditProfileView()
            .environmentObject(SessionStore())
    }
}
