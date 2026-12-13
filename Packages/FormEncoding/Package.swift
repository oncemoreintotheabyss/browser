// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "FormEncoding",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "FormEncoding",
      targets: ["FormEncoding"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../WebURL"),
    // Tests only: names the subtests of the files ported by hand.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "FormEncoding",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "FormEncodingTests",
      dependencies: ["ConformanceRunner", "FormEncoding", "WebURL", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
