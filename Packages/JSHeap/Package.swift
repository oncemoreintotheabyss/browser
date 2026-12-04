// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSHeap",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSHeap",
      targets: ["JSHeap"]
    )
  ],
  targets: [
    .target(
      name: "JSHeap",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "JSHeapBenchmark",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSHeapTests",
      dependencies: ["JSHeap"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
