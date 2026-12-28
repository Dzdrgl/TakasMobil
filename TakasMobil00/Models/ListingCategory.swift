//
//  ListingCategory.swift
//  TakasMobil00
//

import Foundation

/// Ham değerler Firestore'da saklanır, değiştirilmemeli.
enum ListingCategory: String, CaseIterable, Identifiable {
    case electronics
    case clothing
    case books
    case home
    case sports
    case toys
    case music
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .electronics: return "Elektronik"
        case .clothing: return "Giyim"
        case .books: return "Kitap"
        case .home: return "Ev ve Yaşam"
        case .sports: return "Spor"
        case .toys: return "Oyuncak"
        case .music: return "Müzik"
        case .other: return "Diğer"
        }
    }
}
