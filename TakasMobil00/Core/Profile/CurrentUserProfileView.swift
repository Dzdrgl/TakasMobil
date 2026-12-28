//
//  CurrentUserProfileView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//

import SwiftUI
struct CurrentUserProfileView: View {
    @EnvironmentObject var sessionStore: SessionStore
    var gradient: LinearGradient{
        return LinearGradient(gradient: Gradient(colors: [Color.blue, Color.gray, Color.blue]), startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    HStack {
                        VStack {
                            if let profileImageUrl = sessionStore.session?.profileImageUrl {
                                StoredImage(id: profileImageUrl, placeholder: "person")
                                    .scaledToFill()
                                    .frame(width: 130, height: 130)
                                    .clipShape(Circle())
                            } else {
                                Image(systemName: "person")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 130, height: 130)
                                    .clipShape(Circle())
                            }
                    
                            VStack {
                                if let username = sessionStore.session?.username {
                                    Text(username)
                                        .font(.title)
                                        .foregroundStyle(.black)
                                }
                                if let country = sessionStore.session?.country {
                                    Text(country)
                                        .font(.title3)
                                        .foregroundStyle(.black)
                                }
                            }
                        }
                    }
                        
                    LazyVGrid(columns: [GridItem(.flexible())]) {
                        Group {
                            NavigationLink("Profili Düzenle") {
                                EditProfileView()
                            }
                            NavigationLink("İlanlarım") {
                                MyPostView()
                            }
                            NavigationLink("Eşleşme Önerileri") {
                                MatchSuggestionsView()
                            }
                            NavigationLink("Takas Teklifleri") {
                                TradeOffersView()
                            }
                            NavigationLink("Ayarlar") {
                                SettingsView()
                            }
                            NavigationLink("Favoriler") {
                                FavoritesView()
                            }
                            Button(action: {
                                sessionStore.logOut()
                            }) {
                                Text("Çıkış Yap")
                                    .foregroundStyle(.red)
                            }
                        }
                        .font(.headline.bold())
                        .padding()
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .padding()
                }
                
            }
            .background(gradient.opacity(0.2))
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
