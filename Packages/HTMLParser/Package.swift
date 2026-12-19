// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "HTMLParser",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "HTMLParser",
      targets: ["HTMLParser"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../Infra"),
  ],
  targets: [
    .target(
      name: "HTMLParser",
      dependencies: ["Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "HTMLParserTests",
      dependencies: ["ConformanceRunner", "HTMLParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
