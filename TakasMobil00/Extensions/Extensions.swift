//
//  Extensions.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 6/23/23.
//

import Foundation

extension Encodable{
    func asDictionary() throws -> [String: Any]{
        let data  = try JSONEncoder().encode(self)
        guard let dictionary = try JSONSerialization.jsonObject(with: data, options: .allowFragments) as? [String: Any]
        else{
            throw NSError()
        }
        return dictionary
    }
}

extension Decodable{
    init(fromDictionary: Any) throws {
        let data = try JSONSerialization.data(withJSONObject: fromDictionary, options: .prettyPrinted)
        let decoder = JSONDecoder()
        self = try decoder.decode(Self.self, from: data )
    }
}

extension String{
    func splitString() -> [String] {
        var stringArray: [String] = []
        let trimmed = String(self.filter{ !"\n\t\r".contains($0)})
        
        for (index, _) in trimmed.enumerated() {
            let prefixIndex = index+1
            let substringPrefix = String(trimmed.prefix(prefixIndex)).lowercased()
            stringArray.append(substringPrefix)
        }
        return stringArray
    }
}
extension Date {
    /// "az önce", "5 dakika önce" gibi.
    func timeAgo(until now: Date = Date()) -> String {
        guard now.timeIntervalSince(self) >= 60 else { return "az önce" }
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "tr_TR")
        let formatter = DateComponentsFormatter()
        formatter.calendar = calendar
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.year, .month, .day, .hour, .minute]
        formatter.maximumUnitCount = 1
        return formatter.string(from: self, to: now).map { $0 + " önce" } ?? ""
    }
}
