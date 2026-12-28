//
//  EditProfileView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/12/23.
//

import SwiftUI

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var sessionStore: SessionStore
    private let cities = TemelVeriler().ilAdlari

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var country: String = ""
    @State private var photo: PickedPhoto?
    @State private var didLoad = false
    @State private var isSaving = false
    @State private var showAlert = false
    @State private var error = ""

    var body: some View {
        VStack(spacing: 16) {
            PhotoPickerButton(photo: $photo, maxSide: PickedPhoto.profileSide) {
                profileImage
                    .frame(width: 130, height: 130)
                    .clipShape(Circle())
            }
            EditProfileRowView(title: "Ad", placeholder: "Adın", text: $firstName)
            EditProfileRowView(title: "Soyad", placeholder: "Soyadın", text: $lastName)
            Text("Diğer kullanıcılar soyadının yalnızca ilk harfini görür.")
                .font(.footnote)
                .foregroundStyle(.secondary)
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
            ToolbarItem(placement: .topBarLeading) {
                Button("İptal") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Uygula") { save() }
                    .disabled(isSaving)
            }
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
        if let photo = photo {
            Image(uiImage: photo.image)
                .resizable()
                .scaledToFill()
        } else {
            AvatarView(name: PersonName.display(first: firstName, last: lastName), imageId: sessionStore.session?.profileImageUrl ?? "", size: 130)
        }
    }

    private func loadCurrentValues() {
        guard !didLoad, let user = sessionStore.session else { return }
        didLoad = true
        (firstName, lastName) = PersonName.parts(of: user.username)
        country = user.country
    }

    private func save() {
        guard let user = sessionStore.session else { return }
        let newUsername = PersonName.display(first: firstName, last: lastName)
        guard !firstName.trimmingCharacters(in: .whitespaces).isEmpty, !lastName.trimmingCharacters(in: .whitespaces).isEmpty else {
            error = "Adını ve soyadını yaz."
            showAlert = true
            return
        }
        isSaving = true
        StorageService.editProfile(user: user, username: newUsername, country: country, imageData: photo?.data, onSuccess: { newImageUrl in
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
#Preview {
    EditProfileView()
        .environmentObject(SessionStore())
}
