// A fixture package for the conformance specs: opted in by depending on ConformanceRunner.
// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Delta",
  dependencies: [
    .package(path: "../ConformanceRunner")
  ]
)
