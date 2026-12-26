// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "BrowserUI",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "BrowserUI",
      targets: ["BrowserUI"]
    )
  ],
  dependencies: [
    .package(path: "../BrowserData"),
    .package(path: "../EngineInterface"),
    .package(path: "../ReaderMode"),
  ],
  targets: [
    .target(
      name: "BrowserUI",
      dependencies: ["BrowserData", "EngineInterface", "ReaderMode"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "BrowserUITests",
      dependencies: ["BrowserData", "BrowserUI", "EngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
