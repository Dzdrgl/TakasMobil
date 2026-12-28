//
//  MainTabView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//

import SwiftUI

struct MainTabView: View {
    private enum Tab { case home, search, newListing, chat, profile }

    @EnvironmentObject private var sessionStore: SessionStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var selection = Tab.home

    var body: some View {
        TabView(selection: $selection) {
            FeedView()
                .tabItem {
                    Label("Öne Çıkanlar", systemImage: "sparkles")
                }
                .tag(Tab.home)
            SearchView()
                .tabItem {
                    Label("Ara", systemImage: "magnifyingglass")
                }
                .tag(Tab.search)
            UploadPostView(onPublished: { selection = .home })
                .tabItem {
                    Label("Yeni İlan", systemImage: "plus.square")
                }
                .tag(Tab.newListing)
            ChatListView()
                .tabItem {
                    Label("Sohbet", systemImage: "ellipsis.message")
                }
                .tag(Tab.chat)
            CurrentUserProfileView()
                .tabItem {
                    Label("Profil", systemImage: "person")
                }
                .tag(Tab.profile)
        }
        .tint(.blue)
        .task { await sessionStore.refreshEmailVerification() }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                Task { await sessionStore.refreshEmailVerification() }
            }
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(SessionStore())
}
