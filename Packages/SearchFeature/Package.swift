// swift-tools-version: 6.4
import PackageDescription

/// Swift 6 language mode plus the features that will be the default in Swift 7.
let swiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("ImmutableWeakCaptures")
]

let package = Package(
    name: "SearchFeature",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "SearchDomain", targets: ["SearchDomain"])
    ],
    targets: [
        .target(name: "SearchDomain", swiftSettings: swiftSettings),
        .testTarget(name: "SearchDomainTests", dependencies: ["SearchDomain"], swiftSettings: swiftSettings)
    ]
)
