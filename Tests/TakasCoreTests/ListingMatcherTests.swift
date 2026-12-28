import XCTest
@testable import TakasCore

final class ListingMatcherTests: XCTestCase {
    private let myPhone = PostModel.sample(id: "phone", owner: "ali", category: .electronics, wants: [.books, .sports])

    private func suggestedIds(_ posts: [PostModel]) -> [String] {
        ListingMatcher.suggestions(for: "ali", in: posts).map(\.id)
    }

    func testCollectsWantedCategoriesOfOpenListings() {
        let guitar = PostModel.sample(id: "guitar", category: .music, wants: [.sports, .toys])
        let traded = PostModel.sample(id: "traded", category: .home, wants: [.clothing])
        traded.isTraded = true
        XCTAssertEqual(ListingMatcher.wantedCategories(in: [myPhone, guitar, traded]), [.books, .sports, .toys])
    }

    func testSuggestsListingsBothSidesWant() throws {
        let book = PostModel.sample(id: "book", owner: "bora", category: .books, wants: [.electronics])
        let match = try XCTUnwrap(ListingMatcher.match(myPhone, with: book))
        XCTAssertTrue(match.isMutual)
        XCTAssertTrue(match.isSameCity)
    }

    func testIgnoresListingsOneSideDoesNotWant() {
        let toy = PostModel.sample(id: "toy", owner: "bora", category: .toys, wants: [.electronics])
        let picky = PostModel.sample(id: "picky", owner: "bora", category: .books, wants: [.music])
        XCTAssertEqual(suggestedIds([myPhone, toy, picky]), [])
    }

    func testOwnerWithoutPreferencesIsOpenToOffers() throws {
        let book = PostModel.sample(id: "book", owner: "bora", category: .books)
        let match = try XCTUnwrap(ListingMatcher.match(myPhone, with: book))
        XCTAssertFalse(match.isMutual)
    }

    func testIgnoresTradedAndOwnListings() {
        let traded = PostModel.sample(id: "traded", owner: "bora", category: .books)
        traded.isTraded = true
        let mine = PostModel.sample(id: "mine", owner: "ali", category: .books)
        XCTAssertEqual(suggestedIds([myPhone, traded, mine]), [])
    }

    func testRanksMutualThenSameCityThenNewest() {
        let posts = [
            PostModel.sample(id: "open-far", owner: "b", city: "Ankara", date: 9, category: .books),
            PostModel.sample(id: "open-near", owner: "b", date: 1, category: .books),
            PostModel.sample(id: "mutual-far", owner: "b", city: "Ankara", date: 1, category: .books, wants: [.electronics]),
            PostModel.sample(id: "mutual-near-old", owner: "b", date: 1, category: .sports, wants: [.electronics]),
            PostModel.sample(id: "mutual-near-new", owner: "b", date: 2, category: .books, wants: [.electronics])
        ]
        XCTAssertEqual(suggestedIds(posts + [myPhone]), ["mutual-near-new", "mutual-near-old", "mutual-far", "open-near", "open-far"])
    }

    func testEachListingIsSuggestedOnceWithTheBestOwnListing() {
        let myShirt = PostModel.sample(id: "shirt", owner: "ali", category: .clothing, wants: [.books])
        let book = PostModel.sample(id: "book", owner: "bora", category: .books, wants: [.clothing, .electronics])
        let farPhone = PostModel.sample(id: "far", owner: "ali", city: "Ankara", category: .electronics, wants: [.books])
        let result = ListingMatcher.suggestions(for: "ali", in: [farPhone, myShirt, book])
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.mine.postId, "shirt")
    }

    func testMissingCityIsNotTreatedAsSameCity() {
        let mine = PostModel.sample(id: "m", owner: "ali", city: "", category: .electronics, wants: [.books])
        let book = PostModel.sample(id: "book", owner: "bora", city: "", category: .books)
        XCTAssertEqual(ListingMatcher.match(mine, with: book)?.isSameCity, false)
    }
}
