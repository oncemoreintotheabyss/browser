// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebSecurity",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebSecurity",
      targets: ["WebSecurity"]
    ),
    // Test support for other packages: the Content Security Policy checks of a page run
    // through WPTTestharness.
    .library(
      name: "WPTPagePolicies",
      targets: ["WPTPagePolicies"]
    ),
  ],
  dependencies: [
    .package(path: "../Infra"),
    // Number::toString, for the numbers in a serialized CSP report.
    .package(path: "../JSNumerics"),
    .package(path: "../WebURL"),
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    // Tests only: read the generated security-features pages' markup and script.
    .package(path: "../HTMLParser"),
    .package(path: "../JSParser"),
    // WPTPagePolicies and the tests: Fetch's "get, decode, and split" for the X-Frame-Options values.
    .package(path: "../MIMESniffing"),
    // Tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
    // WPTPagePolicies and the tests: runs the trusted-types pages whole, in JavaScriptCore,
    // judged by upstream's testharness.js.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../FormEncoding"),
    .package(path: "../HTMLElements"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../WPTTestharness"),
    // WPTPagePolicies and the tests: the selectors the sanitizer-api pages query their
    // documents with, and the style the content-security-policy pages' scripts read, from
    // Style's PageStyle.
    .package(path: "../Style"),
    // Tests only: decodes the .sub.dat files the sanitizer-api pages fetch.
    .package(path: "../TextEncoding"),
  ],
  targets: [
    .target(
      name: "WebSecurity",
      dependencies: ["Infra", "JSNumerics", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "WPTPagePolicies",
      dependencies: [
        "DOM", "HTMLElements", "MIMESniffing", "ScriptEngineInterface", "Style", "WebSecurity",
        "WebURL", "WPTTestharness",
        .product(name: "PageStyle", package: "Style"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter WebSecurityTests` is the fast loop.
    .testTarget(
      name: "WebSecurityTests",
      dependencies: ["WebSecurity", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "WebSecurityConformanceTests",
      dependencies: [
        "ConformanceRunner", "DocumentParser", "DOM", "FormEncoding", "HTMLParser", "Infra",
        "JavaScriptCoreEngine", "JSParser", "MIMESniffing", "ScriptEngineInterface",
        "TextEncoding", "WebSecurity", "WebURL", "WPTPagePolicies", "WPTSubtests",
        "WPTTestharness",
        .product(name: "PageStyle", package: "Style"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
