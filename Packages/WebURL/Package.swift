// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebURL",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebURL",
      targets: ["WebURL"]
    )
  ],
  dependencies: [
    .package(path: "../ConformanceRunner"),
    .package(path: "../FormEncoding"),
    .package(path: "../TextEncoding"),
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "WebURL",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebURLTests",
      dependencies: [
        "ConformanceRunner", "FormEncoding", "TextEncoding", "WebURL", "WPTSubtests",
      ],
      exclude: ["ExpectedFailures"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
