import XCTest
@testable import TakasCore

final class ListingFilterTests: XCTestCase {
    private let phone = PostModel.sample(id: "Akıllı Telefon", city: "Ankara", category: .electronics)
    private let novel = PostModel.sample(id: "Roman", city: "Sakarya", category: .books)

    func testEmptyFilterMatchesEverything() {
        XCTAssertTrue(ListingFilter().matches(phone))
        XCTAssertTrue(ListingFilter(text: "   ").matches(novel))
    }

    func testSearchIgnoresCaseAndTurkishCharacters() {
        for text in ["akıllı", "AKILLI", "akilli", "telefon akıllı"] {
            XCTAssertTrue(ListingFilter(text: text).matches(phone), text)
        }
        XCTAssertEqual(ListingFilter.normalize("İĞÜŞÖÇ"), "igusoc")
    }

    func testEveryWordMustMatch() {
        XCTAssertFalse(ListingFilter(text: "akıllı saat").matches(phone))
    }

    func testSearchIncludesDescription() {
        novel.description = "Az kullanılmış"
        XCTAssertTrue(ListingFilter(text: "kullanilmis").matches(novel))
    }

    func testFiltersAreCombined() {
        XCTAssertTrue(ListingFilter(category: .electronics, city: "Ankara").matches(phone))
        XCTAssertFalse(ListingFilter(category: .electronics, city: "Sakarya").matches(phone))
        XCTAssertFalse(ListingFilter(category: .books).matches(phone))
    }

    func testListingsWithoutCategoryAppearOnlyWhenCategoryIsNotFiltered() {
        let old = PostModel.sample(id: "Eski")
        XCTAssertTrue(ListingFilter().matches(old))
        XCTAssertFalse(ListingFilter(category: .other).matches(old))
    }
}
