//
//  ReportReason.swift
//  TakasMobil00
//

import Foundation

/// Ham değerler Firestore'da saklanır ve güvenlik kurallarında denetlenir.
enum ReportReason: String, CaseIterable, Identifiable {
    case spam
    case inappropriate
    case fraud
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spam: return "Spam veya yanıltıcı"
        case .inappropriate: return "Uygunsuz içerik"
        case .fraud: return "Dolandırıcılık"
        case .other: return "Diğer"
        }
    }
}
