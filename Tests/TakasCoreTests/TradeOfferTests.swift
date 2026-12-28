import XCTest
@testable import TakasCore

final class TradeOfferTests: XCTestCase {
    private let offer = TradeOffer(
        offered: PostModel.sample(id: "a1", owner: "ali").tradeListing,
        requested: PostModel.sample(id: "b1", owner: "bora").tradeListing,
        createdAt: 1
    )

    func testNewOfferIsPendingBetweenTheTwoOwners() {
        XCTAssertEqual(offer.id, "a1_b1")
        XCTAssertEqual(offer.fromUserId, "ali")
        XCTAssertEqual(offer.toUserId, "bora")
        XCTAssertEqual(offer.status, .pending)
    }

    func testOnlyReceiverCanAcceptOrReject() {
        for status in [TradeOfferStatus.accepted, .rejected] {
            XCTAssertTrue(offer.canTransition(to: status, by: "bora"))
            XCTAssertFalse(offer.canTransition(to: status, by: "ali"))
            XCTAssertFalse(offer.canTransition(to: status, by: "can"))
        }
    }

    func testOnlySenderCanCancel() {
        XCTAssertTrue(offer.canTransition(to: .cancelled, by: "ali"))
        XCTAssertFalse(offer.canTransition(to: .cancelled, by: "bora"))
    }

    func testClosedOfferCannotChange() {
        for status in [TradeOfferStatus.accepted, .rejected, .cancelled] {
            var closed = offer
            closed.status = status
            XCTAssertFalse(closed.canTransition(to: .accepted, by: "bora"))
            XCTAssertFalse(closed.canTransition(to: .cancelled, by: "ali"))
        }
    }

    func testOfferSurvivesEncoding() throws {
        let data = try JSONEncoder().encode(offer)
        XCTAssertEqual(try JSONDecoder().decode(TradeOffer.self, from: data), offer)
    }
}
