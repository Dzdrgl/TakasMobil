//
//  PostCard.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/30/23.
//

import Foundation
import FirebaseAuth
class PostCardService: ObservableObject{
    @Published var post: PostModel!
    @Published var isLiked = false

    init(post: PostModel) {
        self.post = post
        hasLikedPost()
    }
    
    func hasLikedPost() {
        guard let currentUserID = Auth.auth().currentUser?.uid else {
            isLiked = false
            return
        }
        isLiked = post.likes[currentUserID] == true
    }

    func like() {
        setLiked(true)
    }

    func unlike() {
        setLiked(false)
    }

    private func setLiked(_ liked: Bool) {
        guard let userId = Auth.auth().currentUser?.uid, liked != isLiked, !liked || post.ownerId != userId else { return }
        apply(liked, userId: userId)
        PostService.updateLike(post: post, userId: userId, liked: liked) { [weak self] error in
            // Yazma başarısızsa ekrandaki değişikliği geri al.
            if error != nil {
                self?.apply(!liked, userId: userId)
            }
        }
    }

    private func apply(_ liked: Bool, userId: String) {
        post.likes[userId] = liked
        post.likeCount += liked ? 1 : -1
        isLiked = liked
    }
}
