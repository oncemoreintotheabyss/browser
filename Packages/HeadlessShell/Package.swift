// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "HeadlessShell",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .executable(
      name: "HeadlessShell",
      targets: ["HeadlessShell"]
    )
  ],
  dependencies: [
    .package(path: "../DOM"),
    .package(path: "../DocumentLoader"),
    .package(path: "../DocumentParser"),
    .package(path: "../Infra"),
    .package(path: "../TextEncoding"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .executableTarget(
      name: "HeadlessShell",
      dependencies: [
        "DOM", "DocumentLoader", "DocumentParser", "Infra", "TextEncoding", "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "HeadlessShellTests",
      dependencies: ["DocumentLoader", "HeadlessShell", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
