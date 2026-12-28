import XCTest
@testable import TakasCore

final class PersonNameTests: XCTestCase {
    func testShowsOnlyTheSurnameInitial() {
        XCTAssertEqual(PersonName.display(first: " Ayşe  Nur ", last: "yılmaz"), "Ayşe Nur Y.")
        XCTAssertEqual(PersonName.display(first: "Ali", last: "işler"), "Ali İ.")
        XCTAssertEqual(PersonName.display(first: "Ali", last: " "), "Ali")
    }

    func testEditingKeepsTheName() {
        let parts = PersonName.parts(of: "Ayşe Nur Y.")
        XCTAssertEqual(parts.first, "Ayşe Nur")
        XCTAssertEqual(PersonName.display(first: parts.first, last: parts.last), "Ayşe Nur Y.")
        XCTAssertEqual(PersonName.parts(of: "eski_kullanici").first, "eski_kullanici")
        XCTAssertEqual(PersonName.parts(of: "eski_kullanici").last, "")
    }

    func testInitials() {
        XCTAssertEqual(PersonName.initials(of: "Ayşe Nur Y."), "AY")
        XCTAssertEqual(PersonName.initials(of: "ilker"), "İ")
        XCTAssertEqual(PersonName.initials(of: ""), "")
    }
}
