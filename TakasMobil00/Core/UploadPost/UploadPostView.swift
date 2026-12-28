//
//  UploadPostView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/10/23.
//

import SwiftUI

struct UploadPostView: View {
    @EnvironmentObject var sessionStore: SessionStore
    var gradient: LinearGradient{
        return LinearGradient(gradient: Gradient(colors: [Color.green, Color.gray, Color.green]), startPoint: .top, endPoint: .bottom)
    }
    
    @State private var photo: PickedPhoto?
    
    @State private var caption = ""
    @State private var description = ""
    @State private var category: ListingCategory?
    @State private var wantedCategories: Set<ListingCategory> = []
    @State private var isUploading = false
    
    @State private var error: String = ""
    @State private var alertTitle = "Hata"
    @State private var showAlert = false
    
    
    var body: some View {
        NavigationStack{
            ScrollView {
            VStack{
                PhotoPickerButton(photo: $photo, maxSide: 800) {
                    if let photo = photo {
                        Image(uiImage: photo.image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .frame(maxWidth: .infinity, maxHeight: 300)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath.camera")
                            .resizable()
                            .scaledToFit()
                            .foregroundStyle(.black)
                            .frame(width: 150, height: 150)
                    }
                }
                .accessibilityLabel("İlan fotoğrafı seç")
                
                TextField("Başlık bilgisini giriniz..", text: $caption)
                    .textFieldStyle(MyTextFieldStyle())
                    .foregroundStyle(.black)
                    .padding(.horizontal)
                
                Picker("Kategori", selection: $category) {
                    Text("Kategori seçin").tag(ListingCategory?.none)
                    ForEach(ListingCategory.allCases) { category in
                        Text(category.title).tag(Optional(category))
                    }
                }
                .pickerStyle(.menu)

                Menu {
                    ForEach(ListingCategory.allCases) { category in
                        Toggle(category.title, isOn: isWanted(category))
                    }
                } label: {
                    Text(wantedCategoriesTitle)
                }

                Text("İlan Açıklaması")
                    .font(.title3)
                    .fontWeight(.semibold)
                
                TextEditor(text: $description)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .frame(height: 100)
                    .padding(.horizontal)
                    
                Button(action: {
                    uploadPost()
                }) {
                    Text(isUploading ? "Yayınlanıyor..." : "Yayınla")
                        .padding()
                        .frame(width: 150)
                        .foregroundStyle(.blue)
                        .background(Color.green.opacity(0.4))
                }
                .clipShape(Capsule())
                .disabled(isUploading)
                .alert(alertTitle, isPresented: $showAlert) {
                    Button("Tamam", role: .cancel) { }
                } message: {
                    Text(error)
                }
                
            }
            .padding(.vertical)
            }
            .scrollDismissesKeyboard(.interactively)
                .background(gradient.opacity(0.4))
                .navigationTitle("Yeni İlan")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            clear()
                        } label: {
                            Text("İptal")
                                .foregroundStyle(.blue)
                        }
                    }
                }
        }
    }
    
    func clear(){
        self.caption = ""
        self.description = ""
        self.category = nil
        self.wantedCategories = []
        self.photo = nil
    }
    
    func errorCheck() -> String? {
        if caption.trimmingCharacters(in: .whitespaces).isEmpty || photo == nil {
            return "Lütfen tüm alanları doldurunuz."
        }
        return nil
    }
    
    /// Seçilenler, menüdeki sırayla.
    private var selectedWantedCategories: [ListingCategory] {
        ListingCategory.allCases.filter(wantedCategories.contains)
    }

    private var wantedCategoriesTitle: String {
        guard !wantedCategories.isEmpty else { return "Karşılığında ne istersin?" }
        return "İstediklerin: " + selectedWantedCategories.map(\.title).joined(separator: ", ")
    }

    private func isWanted(_ category: ListingCategory) -> Binding<Bool> {
        Binding(get: {
            wantedCategories.contains(category)
        }, set: { isOn in
            if isOn {
                wantedCategories.insert(category)
            } else {
                wantedCategories.remove(category)
            }
        })
    }

    func uploadPost() {
        alertTitle = "Hata"
        if let error = errorCheck() {
            self.error = error
            showAlert = true
            return
        }

        guard let category = category else {
            self.error = "Lütfen bir kategori seçin."
            showAlert = true
            return
        }

        guard let photo = photo, let owner = sessionStore.session else {
            self.error = "Oturum bulunamadı."
            showAlert = true
            return
        }

        isUploading = true
        StorageService.savePost(owner: owner, caption: caption, geoLocation: owner.country, description: description, category: category, wantedCategories: selectedWantedCategories, imageData: photo.data, onSuccess: {
            isUploading = false
            clear()
            alertTitle = "İlanın yayınlandı"
            self.error = "Ana sayfada ve profilinde görebilirsin."
            showAlert = true
        }) { errorMessage in
            isUploading = false
            self.error = errorMessage
            showAlert = true
        }
    }
}
