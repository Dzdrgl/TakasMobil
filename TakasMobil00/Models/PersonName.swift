//
//  PersonName.swift
//  TakasMobil00
//

import Foundation

/// Başkalarına yalnızca ad ve soyadın ilk harfi gösterilir: "Ayşe Y."
enum PersonName {
    private static let turkish = Locale(identifier: "tr_TR")

    static func display(first: String, last: String) -> String {
        let first = first.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard let initial = last.trimmingCharacters(in: .whitespaces).first else { return first }
        return "\(first) \(String(initial).uppercased(with: turkish))."
    }

    /// Düzenleme ekranı için `display` sonucunu ayırır. Eski kullanıcı adları ad sayılır.
    static func parts(of display: String) -> (first: String, last: String) {
        let words = display.split(separator: " ")
        guard words.count > 1, let last = words.last, last.count == 2, last.hasSuffix(".") else { return (display, "") }
        return (words.dropLast().joined(separator: " "), String(last))
    }

    /// Fotoğrafı olmayan kullanıcıların simgesinde görünür.
    static func initials(of display: String) -> String {
        let words = display.split(separator: " ")
        let letters = [words.first, words.count > 1 ? words.last : nil].compactMap { $0?.first }
        return String(letters).uppercased(with: turkish)
    }
}
