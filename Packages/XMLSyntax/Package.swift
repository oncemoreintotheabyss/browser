// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "XMLSyntax",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    // Bytes to text: encoding detection and decoding through TextEncoding.
    .library(
      name: "XMLDecoding",
      targets: ["XMLDecoding"]
    ),
    // Text to tokens and tree events. Depends on nothing, so packages TextEncoding's own tests
    // use can depend on it without linking TextEncoding twice.
    .library(
      name: "XMLSyntax",
      targets: ["XMLSyntax"]
    ),
  ],
  dependencies: [
    // Tests only: the conformance ratchet.
    .package(path: "../ConformanceRunner"),
    // XMLDecoding only: decoding a document's bytes.
    .package(path: "../TextEncoding"),
  ],
  targets: [
    .target(
      name: "XMLDecoding",
      dependencies: ["TextEncoding", "XMLSyntax"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "XMLSyntax",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "XMLSyntaxTests",
      dependencies: ["ConformanceRunner", "TextEncoding", "XMLDecoding", "XMLSyntax"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
