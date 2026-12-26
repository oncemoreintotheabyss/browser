// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "ReaderMode",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "ReaderMode",
      targets: ["ReaderMode"]
    )
  ],
  dependencies: [
    .package(path: "../ArticleExtraction"),
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "ReaderMode",
      dependencies: ["ArticleExtraction", "DOM", "DocumentParser", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "ReaderModeTests",
      dependencies: ["ReaderMode"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
