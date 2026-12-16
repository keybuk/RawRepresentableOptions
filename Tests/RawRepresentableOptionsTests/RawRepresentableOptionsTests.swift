//
//  RawRepresentableOptionsTests.swift
//  RawRepresentableOptions
//
//  Created by Scott James Remnant on 10/7/26.
//

import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacrosGenericTestSupport
import Testing

// Macro implementations build for the host, so the corresponding module is not available when cross-compiling.
// Cross-compiled tests may still make use of the macro itself in end-to-end tests.
#if canImport(RawRepresentableOptionsMacros)
import RawRepresentableOptionsMacros

/// Asserts that the macro expands to the expected source, recording any failure as a Swift Testing issue.
///
/// `SwiftSyntaxMacrosTestSupport` reports failures through XCTest, which Swift Testing does not always treat as
/// a test failure.
///
/// `conformances` are the protocols that the struct does not already conform to, which the compiler works out
/// when expanding the macro.
func assertMacroExpansion(
    _ originalSource: String,
    expandedSource: String,
    diagnostics: [DiagnosticSpec] = [],
    conformances: [TypeSyntax] = ["RawRepresentable", "Sendable"],
    fileID: StaticString = #file,
    filePath: StaticString = #filePath,
    line: UInt = #line,
    column: UInt = #column,
) {
    SwiftSyntaxMacrosGenericTestSupport.assertMacroExpansion(
        originalSource,
        expandedSource: expandedSource,
        diagnostics: diagnostics,
        macroSpecs: [
            "RawRepresentableOptions": MacroSpec(type: RawRepresentableOptionsMacro.self, conformances: conformances),
        ],
        failureHandler: { failure in
            Issue.record(
                Comment(rawValue: failure.message),
                sourceLocation: Testing.SourceLocation(
                    fileID: failure.location.fileID,
                    filePath: failure.location.filePath,
                    line: failure.location.line,
                    column: failure.location.column,
                ),
            )
        },
        fileID: fileID,
        filePath: filePath,
        line: line,
        column: column,
    )
}
#endif

@MainActor
struct RawRepresentableOptionsTests {
    @Test
    func `@RawRepresentableOptions wraps Options enum`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test {
                private enum Options: String {
                    case frodo
                    case bilbo
                }

                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions can only be applied to a struct`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            enum Test {
                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            enum Test {
                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@RawRepresentableOptions can only be applied to a struct",
                    line: 1,
                    column: 1,
                ),
            ],
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions requires a member enum named Options`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                private enum Fellowship: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test {
                private enum Fellowship: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@RawRepresentableOptions requires a member enum named Options",
                    line: 1,
                    column: 1,
                ),
            ],
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions requires the Options enum to declare a raw type`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                private enum Options {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test {
                private enum Options {
                    case frodo
                    case bilbo
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@RawRepresentableOptions requires the Options enum to declare a raw type",
                    line: 3,
                    column: 18,
                ),
            ],
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions does not support conditional compilation in the Options enum`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                private enum Options: String {
                    case frodo
                    #if DEBUG
                    case bilbo
                    #endif
                }
            }
            """,
            expandedSource: """
            struct Test {
                private enum Options: String {
                    case frodo
                    #if DEBUG
                    case bilbo
                    #endif
                }

                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@RawRepresentableOptions does not support conditional compilation in the Options enum",
                    line: 5,
                    column: 9,
                ),
            ],
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions ignores other member enums`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test: Codable {
                enum CodingKeys: String, CodingKey {
                    case rawValue
                }

                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test: Codable {
                enum CodingKeys: String, CodingKey {
                    case rawValue
                }

                private enum Options: String {
                    case frodo
                    case bilbo
                }

                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions works when struct already conforms to RawRepresentable`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test: RawRepresentable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test: RawRepresentable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }

                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }
            """,
            conformances: [],
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions works when struct already conforms to Sendable`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test: Sendable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test: Sendable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }

                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable {
            }
            """,
            conformances: ["RawRepresentable"],
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions provides CaseIterable conformance`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test: CaseIterable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test: CaseIterable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }

                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                static let allCases: [Self] = [.frodo, .bilbo]

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions provides CaseIterable conformance when module qualified`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test: Swift.CaseIterable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test: Swift.CaseIterable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }

                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                static let allCases: [Self] = [.frodo, .bilbo]

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions synthesized members have parent access`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            public struct Test: CaseIterable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }
            }
            """,
            expandedSource: """
            public struct Test: CaseIterable {
                private enum Options: String {
                    case frodo
                    case bilbo
                }

                public static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                public static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                public static let allCases: [Self] = [.frodo, .bilbo]

                public typealias RawValue = String

                public var rawValue: RawValue

                public init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions synthesized members have extension access`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            public extension Outer {
                @RawRepresentableOptions
                struct Test: CaseIterable {
                    private enum Options: String {
                        case frodo
                        case bilbo
                    }
                }
            }
            """,
            expandedSource: """
            public extension Outer {
                struct Test: CaseIterable {
                    private enum Options: String {
                        case frodo
                        case bilbo
                    }

                    public static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                    public static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                    public static let allCases: [Self] = [.frodo, .bilbo]

                    public typealias RawValue = String

                    public var rawValue: RawValue

                    public init(rawValue: RawValue) {
                        self.rawValue = rawValue
                    }
                }
            }

            extension Outer.Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions synthesized members prefer explicit access over extension`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            public extension Outer {
                @RawRepresentableOptions
                internal struct Test: CaseIterable {
                    private enum Options: String {
                        case frodo
                        case bilbo
                    }
                }
            }
            """,
            expandedSource: """
            public extension Outer {
                internal struct Test: CaseIterable {
                    private enum Options: String {
                        case frodo
                        case bilbo
                    }

                    static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                    static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                    static let allCases: [Self] = [.frodo, .bilbo]

                    typealias RawValue = String

                    var rawValue: RawValue

                    init(rawValue: RawValue) {
                        self.rawValue = rawValue
                    }
                }
            }

            extension Outer.Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions works when enum cases have raw values`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test: CaseIterable {
                private enum Options: Int {
                    case frodo = 33
                    case bilbo = 111
                }
            }
            """,
            expandedSource: """
            struct Test: CaseIterable {
                private enum Options: Int {
                    case frodo = 33
                    case bilbo = 111
                }

                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                static let allCases: [Self] = [.frodo, .bilbo]

                typealias RawValue = Int

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions works when enum cases are backticked`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test: CaseIterable {
                private enum Options: String {
                    case `frodo`
                    case `bilbo`
                }
            }
            """,
            expandedSource: """
            struct Test: CaseIterable {
                private enum Options: String {
                    case `frodo`
                    case `bilbo`
                }

                static let `frodo`: Self = Self(rawValue: Options.`frodo`.rawValue)

                static let `bilbo`: Self = Self(rawValue: Options.`bilbo`.rawValue)

                static let allCases: [Self] = [.`frodo`, .`bilbo`]

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }

    @Test
    func `@RawRepresentableOptions repeats documentation and attributes of enum cases`() throws {
        #if canImport(RawRepresentableOptionsMacros)
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                private enum Options: String {
                    /// The ring bearer.
                    case frodo
                    @available(*, deprecated)
                    case bilbo
                }
            }
            """,
            expandedSource: """
            struct Test {
                private enum Options: String {
                    /// The ring bearer.
                    case frodo
                    @available(*, deprecated)
                    case bilbo
                }

                /// The ring bearer.
                static let frodo: Self = Self(rawValue: Options.frodo.rawValue)

                @available(*, deprecated)
                static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)

                typealias RawValue = String

                var rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
        #else
        try Test.cancel("macros are only supported when running tests for the host platform")
        #endif
    }
}
