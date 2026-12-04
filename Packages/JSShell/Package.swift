// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSShell",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .executable(
      name: "JSShell",
      targets: ["JSShell"]
    )
  ],
  dependencies: [
    .package(path: "../JSHeap"),
    .package(path: "../JSInterpreter"),
  ],
  targets: [
    .executableTarget(
      name: "JSShell",
      dependencies: ["JSHeap", "JSInterpreter"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSShellTests",
      dependencies: ["JSShell"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
