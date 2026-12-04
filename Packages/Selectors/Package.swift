// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Selectors",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Selectors",
      targets: ["Selectors"]
    )
  ],
  dependencies: [
    .package(path: "../CSSParser")
  ],
  targets: [
    .target(
      name: "Selectors",
      dependencies: ["CSSParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "SelectorsTests",
      dependencies: ["Selectors"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
