//
//  FeedView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//

import SwiftUI

struct FeedView: View {
    @EnvironmentObject var session: SessionStore
    @StateObject private var feed = FeedStore()
    var gradient: LinearGradient{
        return LinearGradient(gradient: Gradient(colors: [Color.blue, Color.gray, Color.blue]), startPoint: .top, endPoint: .bottom)
    }
    
    
    var body: some View {
        NavigationStack {
            ScrollView{
                LazyVStack(spacing: 8){
                    ForEach(feed.posts.filter { !session.isBlocked($0.ownerId) }){ post in
                        FeedCellView(post: post)
                        Divider()
                        
                    }
                    if let error = feed.errorMessage {
                        Text(error)
                            .foregroundStyle(.gray)
                            .padding()
                    } else if feed.hasMore {
                        ProgressView()
                            .padding()
                            .task(id: feed.posts.count) { await feed.loadMore() }
                    } else if feed.posts.isEmpty {
                        Text("Henüz ilan yok.")
                            .foregroundStyle(.gray)
                            .padding()
                    }
                }
                .navigationTitle("Ana Sayfa")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar{
                    ToolbarItem(placement: .topBarLeading) {
                        Text("TAKAS")
                            .font(.system(size: 28, weight: .heavy, design: .rounded))
                            .foregroundStyle(.green.opacity(0.8))
                    }
                }
            }
            .background(gradient.opacity(0.3).ignoresSafeArea(.all))
            .refreshable { await feed.refresh() }
            .task { await feed.refreshIfNeeded() }
            
        }
    }
}

