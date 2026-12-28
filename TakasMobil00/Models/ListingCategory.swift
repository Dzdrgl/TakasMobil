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

    var symbol: String {
        switch self {
        case .electronics: return "desktopcomputer"
        case .clothing: return "tshirt"
        case .books: return "book"
        case .home: return "house"
        case .sports: return "figure.run"
        case .toys: return "gamecontroller"
        case .music: return "music.note"
        case .other: return "square.grid.2x2"
        }
    }
}
