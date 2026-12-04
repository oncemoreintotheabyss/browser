// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSBytecode",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSBytecode",
      targets: ["JSBytecode"]
    )
  ],
  dependencies: [
    .package(path: "../JSParser")
  ],
  targets: [
    .target(
      name: "JSBytecode",
      dependencies: ["JSParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSBytecodeTests",
      dependencies: ["JSBytecode"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
