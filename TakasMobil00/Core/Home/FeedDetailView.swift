//
//  FeedDetailView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//

import SwiftUI
import SDWebImageSwiftUI
import FirebaseAuth

struct FeedDetailView: View {
    
    var post: PostModel
    @State private var user: User? = nil
    @State private var showingOfferSheet = false

    private var isOwnPost: Bool {
        post.ownerId == Auth.auth().currentUser?.uid
    }
    
    var body: some View {
        ScrollView{
            HStack{
                WebImage(url: URL(string: user?.profileImageUrl ?? post.profile))
                    .resizable()
                    .placeholder(Image(systemName: "person"))
                    .scaledToFit()
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
                    .shadow(color: .blue, radius: 3)
                Spacer()
                VStack{
                    Text(user?.username ?? post.username)
                        .font(.title2)
                        .foregroundColor(.black)

                    if user != nil{
                        Text(user!.country)
                            .font(.footnote)
                            .foregroundColor(.black)
                    }
                }
                Spacer()
            }
            .padding(.leading,8)
            .padding(.trailing,8)
            WebImage(url: URL(string: post.mediaUrl))
                .resizable()
                .placeholder(Image(systemName: "camera"))
                .aspectRatio(contentMode: .fill)
                .frame(width: UIScreen.main.bounds.size.width, height: 400, alignment: .center)
                .clipped()
            VStack {
                
                Text(post.caption)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .font(.footnote)
                if let category = post.listingCategory {
                    Text(category.title)
                        .font(.footnote)
                        .foregroundColor(.gray)
                }
                if !post.wantedListingCategories.isEmpty {
                    Text("Karşılığında: " + post.wantedListingCategories.map(\.title).joined(separator: ", "))
                        .font(.footnote)
                        .foregroundColor(.gray)
                }
                Text(post.description)
                    .padding(.top, 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .font(.footnote)
            }
            .padding(.vertical, 10)

            if post.isTraded == true {
                Text("Bu ilan takas edildi")
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
            } else if !isOwnPost {
                Button("Takas Teklif Et") {
                    showingOfferSheet = true
                }
                .buttonStyle(.borderedProminent)
                .padding(.bottom, 10)
            }
            
           
            
        }
        .background(.gray.opacity(0.5))
        .navigationTitle("İlan Detayı")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar{
            if let unwrappedUser = user, !isOwnPost {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: PostChatView(user: unwrappedUser, post: post)) {
                        Image(systemName: "arrow.up.message")
                            .imageScale(.large)
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        
        .sheet(isPresented: $showingOfferSheet) {
            SendOfferView(requestedPost: post)
        }
        .onAppear{
            AuthService.userData(userId: post.ownerId) { result in
                switch result {
                case .success(let user):
                    self.user = user
                case .failure(let error):
                    print("Error retrieving user data: \(error.localizedDescription)")
                }
            }
        }
    }
}
