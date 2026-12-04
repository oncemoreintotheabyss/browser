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
    .package(path: "../CSSParser"),
    // For the tests only: the library reaches a tree through `SelectorTree`
    // and must not depend on the DOM package.
    .package(path: "../DOM"),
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
      dependencies: ["DOM", "Selectors"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
