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
    .package(path: "../DocumentParser"),
  ],
  targets: [
    .executableTarget(
      name: "HeadlessShell",
      dependencies: ["DOM", "DocumentParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "HeadlessShellTests",
      dependencies: ["HeadlessShell"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
