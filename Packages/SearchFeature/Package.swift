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

/// UI code runs on the main actor unless stated otherwise.
let uiSwiftSettings = swiftSettings + [.defaultIsolation(MainActor.self)]

let package = Package(
    name: "SearchFeature",
    defaultLocalization: "en",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "SearchDomain", targets: ["SearchDomain"]),
        .library(name: "SearchData", targets: ["SearchData"]),
        .library(name: "SearchPresentation", targets: ["SearchPresentation"])
    ],
    targets: [
        .target(name: "SearchDomain", swiftSettings: swiftSettings),
        .target(name: "SearchData", dependencies: ["SearchDomain"], swiftSettings: swiftSettings),
        .target(
            name: "SearchPresentation",
            dependencies: ["SearchDomain"],
            resources: [.process("Resources")],
            swiftSettings: uiSwiftSettings
        ),
        .testTarget(name: "SearchDomainTests", dependencies: ["SearchDomain"], swiftSettings: swiftSettings),
        .testTarget(
            name: "SearchDataTests",
            dependencies: ["SearchData"],
            resources: [.process("Fixtures")],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "SearchPresentationTests",
            dependencies: ["SearchPresentation"],
            swiftSettings: uiSwiftSettings
        )
    ]
)
