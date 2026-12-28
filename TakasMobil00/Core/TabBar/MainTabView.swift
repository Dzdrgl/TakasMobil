//
//  MainTabView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//

import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView{
            FeedView()
                .tabItem {
                    Label("Ana Sayfa", systemImage: "house")
                }
            SearchView()
                .tabItem {
                    Label("Ara", systemImage: "magnifyingglass")
                }
            UploadPostView()
                .tabItem {
                    Label("Yeni İlan", systemImage: "plus.square")
                }
            ChatListView()
                .tabItem {
                    Label("Sohbet", systemImage: "ellipsis.message")
                }
            CurrentUserProfileView()
                .tabItem {
                    Label("Profil", systemImage: "person")
                }
        }
        .tint(.blue)
    }
}

struct MainTabView_Previews: PreviewProvider {
    static var previews: some View {
        MainTabView()
    }
}
