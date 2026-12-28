//
//  ContentView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 5/22/23.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var sessionStore: SessionStore
    var body: some View {
        Group {
            if sessionStore.session != nil {
                MainTabView()
            } else if sessionStore.isRestoring {
                Text("Takas")
                    .font(.system(size: 48, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(BackgroundRadial.gradient)
            } else {
                LogInView()
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SessionStore())
}
