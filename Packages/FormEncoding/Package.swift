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
    .package(path: "../WebURL")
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
      dependencies: ["FormEncoding", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
