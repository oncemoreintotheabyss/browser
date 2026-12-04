// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSParser",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSParser",
      targets: ["JSParser"]
    )
  ],
  dependencies: [
    .package(path: "../JSLexer")
  ],
  targets: [
    .target(
      name: "JSParser",
      dependencies: ["JSLexer"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSParserTests",
      dependencies: ["JSParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
