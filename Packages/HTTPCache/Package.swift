// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "HTTPCache",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "HTTPCache",
      targets: ["HTTPCache"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../Fetch"),
    .package(path: "../FormEncoding"),
    .package(path: "../WebSecurity"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "HTTPCache",
      dependencies: ["Fetch", "FormEncoding", "WebSecurity", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "HTTPCacheTests",
      dependencies: ["ConformanceRunner", "Fetch", "HTTPCache", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
