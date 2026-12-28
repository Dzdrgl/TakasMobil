//
//  SearchService.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/12/23.
//
import Foundation
import Combine

class SearchService: ObservableObject{
    
    @Published var allUser: [User] = []
    
    /// Yeni üyeler de görünsün diye ekran her açıldığında çağrılır.
    func load() {
        ProfileService.getAllUser { [weak self] result in
            switch result {
            case .success(let users):
                self?.allUser = users
            case .failure(let error):
                print("Error fetching users: \(error.localizedDescription)")
            }
        }
    }
}
