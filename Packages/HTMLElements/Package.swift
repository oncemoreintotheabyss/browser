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
    .package(path: "../ConformanceRunner"),
    .package(path: "../DOM"),
    .package(path: "../TextEncoding"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "HTMLElements",
      dependencies: ["DOM", "TextEncoding", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "HTMLElementsTests",
      dependencies: ["ConformanceRunner", "DOM", "HTMLElements", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
