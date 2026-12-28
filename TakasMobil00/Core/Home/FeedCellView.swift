//
//  FeedCellView.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/9/23.
//
import SwiftUI
import FirebaseAuth

struct FeedCellView: View {
    @ObservedObject var postCardService: PostCardService
    @State private var animate = false
    private let duration: Double = 0.3
    
    private var animationScale: CGFloat {
        postCardService.isLiked ? 0.5 : 2.0
    }
    var post: PostModel
        
    @State private var user: User?
    
    init(post: PostModel) {
        self.post = post
        self.postCardService = PostCardService(post: post)
    }
    
    var body: some View {
        VStack {
            HStack {
                if let unwrappedUser = user {
                    NavigationLink(destination: ProfileView(user: unwrappedUser)) {
                        StoredImage(id: unwrappedUser.profileImageUrl, placeholder: "person.fill")
                            .scaledToFill()
                            .frame(width: 40, height: 40)
                            .clipShape(Circle())
                            .shadow(color: .green, radius: 3)
                    }
                }
                Spacer()
                VStack {
                    Text(user?.username ?? post.username)
                        .font(.title3)
                    VStack {
                        Text(user?.country ?? "" )
                        Text(Date(timeIntervalSince1970: post.date).timeAgo())
                            .font(.footnote)
                            .foregroundStyle(.gray)
                    }
                }
                Spacer()
                VStack {
                    Button(action: {
                        self.animate = true
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + self.duration) {
                            self.animate = false
                            
                            if self.postCardService.isLiked {
                                self.postCardService.unlike()
                            } else {
                                self.postCardService.like()
                            }
                        }
                        
                    }) {
                        Image(systemName: (self.postCardService.isLiked) ? "heart.fill" : "heart")
                            .frame(width: 30, height: 30, alignment: .center)
                            .foregroundStyle((self.postCardService.isLiked) ? .red : .black)
                    }
                    .scaleEffect(animate ? animationScale : 1)
                    .animation(.easeIn(duration: duration), value: animate)
                    
                    Text("\(self.postCardService.post.likeCount) fav")
                        .font(.footnote)
                }
            }
            .padding(.leading, 5)
            .padding(.trailing, 5)
            
            
            NavigationLink(destination: FeedDetailView(post: post)) {
                Color.clear
                    .frame(height: 400)
                    .overlay {
                        StoredImage(id: post.mediaUrl, placeholder: "camera")
                            .scaledToFill()
                    }
                    .clipped()
                    .contentShape(Rectangle())
                
            }
            .offset(y: -10)
            
            
            VStack {
                Text(post.caption)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .font(.footnote)
                Text(post.description)
                    .padding(.top, 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .font(.footnote)
            }
            .padding(.bottom,10)
            .padding(.leading, 10)
            .padding(.trailing,10)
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
