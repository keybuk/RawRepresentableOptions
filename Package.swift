// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import CompilerPluginSupport
import PackageDescription

// Supported versions of swift-syntax, narrowed to one major version by `SWIFT_SYNTAX_VERSION` for testing.
let swiftSyntaxMajor = Context.environment["SWIFT_SYNTAX_VERSION"].flatMap { Int($0) }
let swiftSyntaxVersion: Range<Version> = if let swiftSyntaxMajor {
    Version(swiftSyntaxMajor, 0, 0)..<Version(swiftSyntaxMajor + 1, 0, 0)
} else {
    "600.0.0"..<"605.0.0"
}

let package = Package(
    name: "RawRepresentableOptions",
    platforms: [.macOS(.v10_15), .iOS(.v13), .tvOS(.v13), .watchOS(.v6), .macCatalyst(.v13)],
    products: [
        .library(
            name: "RawRepresentableOptions",
            targets: ["RawRepresentableOptions"],
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", swiftSyntaxVersion),
    ],
    targets: [
        // Macro implementation that performs the source transformation of a macro.
        .macro(
            name: "RawRepresentableOptionsMacros",
            dependencies: [
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            ],
        ),

        // Library that exposes a macro as part of its API, which is used in client programs.
        .target(
            name: "RawRepresentableOptions",
            dependencies: ["RawRepresentableOptionsMacros"],
        ),

        // A client of the library, which is able to use the macro in its own code.
        .executableTarget(
            name: "RawRepresentableOptionsClient",
            dependencies: ["RawRepresentableOptions"],
        ),

        // A test target used to develop the macro implementation.
        .testTarget(
            name: "RawRepresentableOptionsTests",
            dependencies: [
                "RawRepresentableOptions",
                "RawRepresentableOptionsMacros",
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacrosGenericTestSupport", package: "swift-syntax"),
            ],
        ),
    ],
)
