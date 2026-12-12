// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "HTMLElements",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "HTMLElements",
      targets: ["HTMLElements"]
    )
  ],
  dependencies: [
    .package(path: "../DOM"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "HTMLElements",
      dependencies: ["DOM", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "HTMLElementsTests",
      dependencies: ["DOM", "HTMLElements", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
