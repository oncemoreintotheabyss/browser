// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "FormEncoding",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "FormEncoding",
      targets: ["FormEncoding"]
    ),
    // What a page's URLSearchParams and form bodies go through, for whoever connects a script
    // engine to a page.
    .library(
      name: "DocumentForms",
      targets: ["DocumentForms"]
    ),
  ],
  dependencies: [
    .package(path: "../Infra"),
    // DocumentForms and the tests: the seam a page goes through.
    .package(path: "../ScriptEngineInterface"),
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../WebURL"),
    // Tests only: names the subtests of the files ported by hand.
    .package(path: "../WPTSubtests"),
    // Tests only: runs the urlencoded-parser.any.js and urlsearchparams-*.any.js files in
    // JavaScriptCore, with this package's encodings, WebURL's parser, Fetch's header rules,
    // MIMESniffing's parser, and TextEncoding's UTF-8 behind the URLSearchParams, URL,
    // Request, and Response classes.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../Fetch"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../MIMESniffing"),
    .package(path: "../TextEncoding"),
    .package(path: "../WPTTestharness"),
  ],
  targets: [
    .target(
      name: "FormEncoding",
      dependencies: ["Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "DocumentForms",
      dependencies: ["FormEncoding", "ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "FormEncodingTests",
      dependencies: [
        "ConformanceRunner", "DocumentForms", "DocumentParser", "DOM", "Fetch", "FormEncoding",
        "JavaScriptCoreEngine", "MIMESniffing", "ScriptEngineInterface", "TextEncoding", "WebURL",
        "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
