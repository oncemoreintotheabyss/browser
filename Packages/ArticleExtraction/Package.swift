// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "ArticleExtraction",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "ArticleExtraction",
      targets: ["ArticleExtraction"]
    )
  ],
  dependencies: [
    // Conformance tests only: the ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../HTMLElements"),
    .package(path: "../Infra"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "ArticleExtraction",
      dependencies: ["DOM", "DocumentParser", "HTMLElements", "Infra", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter ArticleExtractionTests` is the fast loop.
    .testTarget(
      name: "ArticleExtractionTests",
      dependencies: ["ArticleExtraction", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and whatever only they depend on.
    .testTarget(
      name: "ArticleExtractionConformanceTests",
      dependencies: [
        "ArticleExtraction", "ConformanceRunner", "DOM", "DocumentParser", "Infra", "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
