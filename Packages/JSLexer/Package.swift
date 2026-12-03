// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSLexer",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSLexer",
      targets: ["JSLexer"]
    )
  ],
  targets: [
    .target(
      name: "JSLexer",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSLexerTests",
      dependencies: ["JSLexer"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
