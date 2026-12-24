// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "XMLSyntax",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "XMLSyntax",
      targets: ["XMLSyntax"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchet.
    .package(path: "../ConformanceRunner")
  ],
  targets: [
    .target(
      name: "XMLSyntax",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "XMLSyntaxTests",
      dependencies: ["ConformanceRunner", "XMLSyntax"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
