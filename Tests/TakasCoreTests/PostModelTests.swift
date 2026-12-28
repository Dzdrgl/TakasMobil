import XCTest
@testable import TakasCore

final class PostModelTests: XCTestCase {
    func testDecodesListingsSavedBeforeSwapsExisted() throws {
        let json = """
        {"caption":"Kitap","likes":{"ali":true},"geoLocation":"","description":"","ownerId":"ali","postId":"a1",
         "username":"ali","profile":"","mediaUrl":"","date":1,"likeCount":1}
        """
        let post = try JSONDecoder().decode(PostModel.self, from: Data(json.utf8))
        XCTAssertNil(post.isTraded)
        XCTAssertNil(post.listingCategory)
        XCTAssertEqual(post.wantedListingCategories, [])
        XCTAssertEqual(post.likes["ali"], true)
    }
}
