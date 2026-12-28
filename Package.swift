// swift-tools-version:5.9
import PackageDescription

// Builds the app's Firebase-free logic on its own, so it can be tested quickly
// without Xcode, Firebase or a simulator. The app itself uses the Xcode project.
let package = Package(
    name: "TakasCore",
    targets: [
        .target(
            name: "TakasCore",
            path: "TakasMobil00/Models",
            sources: [
                "ListingCategory.swift",
                "ListingFilter.swift",
                "ListingMatcher.swift",
                "PersonName.swift",
                "PostModel.swift",
                "TradeOffer.swift"
            ]
        ),
        .testTarget(name: "TakasCoreTests", dependencies: ["TakasCore"])
    ]
)
