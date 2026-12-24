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
    .package(path: "../ConformanceRunner"),
    // Decoding a document's bytes.
    .package(path: "../TextEncoding"),
  ],
  targets: [
    .target(
      name: "XMLSyntax",
      dependencies: ["TextEncoding"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "XMLSyntaxTests",
      dependencies: ["ConformanceRunner", "TextEncoding", "XMLSyntax"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
