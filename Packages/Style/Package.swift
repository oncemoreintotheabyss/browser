// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Style",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .executable(
      name: "print-styles",
      targets: ["print-styles"]
    ),
    .library(
      name: "Style",
      targets: ["Style"]
    ),
    // What a page's scripts ask of Style and Selectors: `element.style`,
    // `CSS.supports()`, `getComputedStyle()`, and `querySelector()`, behind
    // ScriptEngineInterface's protocols.
    .library(
      name: "PageStyle",
      targets: ["PageStyle"]
    ),
  ],
  dependencies: [
    // For the tests: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../CSSParser"),
    .package(path: "../DOM"),
    // For the command-line tool and the tests: documents are read from
    // HTML. The library takes a DOMTree and does not depend on it. PageStyle
    // is handed the page's DocumentTree.
    .package(path: "../DocumentParser"),
    .package(path: "../Infra"),
    .package(path: "../Selectors"),
    .package(path: "../StyleOutput"),
    // Font metrics for the font-relative units, through `TextMeasuring`.
    .package(path: "../Typesetting"),
    // For the tests: the upstream totals of the web-platform-tests rows.
    .package(path: "../WPTSubtests"),
    // For the tests: css/selectors pages run in JavaScriptCore with testharness.js.
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../WPTTestharness"),
    // For PageStyle: the seam a page's scripts reach style through.
    .package(path: "../ScriptEngineInterface"),
  ],
  targets: [
    .target(
      name: "Style",
      dependencies: ["CSSParser", "DOM", "Infra", "Selectors", "StyleOutput", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "PageStyle",
      dependencies: [
        "CSSParser", "DocumentParser", "DOM", "ScriptEngineInterface", "Selectors", "Style",
        "StyleOutput", "Typesetting",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "StyleTool",
      dependencies: ["DOM", "DocumentParser", "Style", "StyleOutput", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "print-styles",
      dependencies: ["StyleTool"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter StyleTests` is the fast loop.
    .testTarget(
      name: "StyleTests",
      dependencies: [
        "CSSParser", "DocumentParser", "DOM", "PageStyle", "ScriptEngineInterface", "Selectors",
        "Style", "StyleOutput", "StyleTool", "Typesetting",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "StyleConformanceTests",
      dependencies: [
        "ConformanceRunner", "CSSParser", "DocumentParser", "DOM", "Infra", "JavaScriptCoreEngine",
        "PageStyle", "ScriptEngineInterface", "Selectors", "Style", "StyleOutput", "WPTSubtests",
        "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
