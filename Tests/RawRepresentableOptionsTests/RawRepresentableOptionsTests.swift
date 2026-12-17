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
// Cross-compiled tests still make use of the macro itself in the end-to-end tests.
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
            "Option": MacroSpec(type: OptionMacro.self),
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

@MainActor
struct RawRepresentableOptionsTests {
    @Test("@RawRepresentableOptions wraps Options enum")
    func wrapsOptionsEnum() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions can only be applied to a struct")
    func canOnlyBeAppliedToAStruct() {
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
    }

    @Test("@RawRepresentableOptions requires a member enum named Options")
    func requiresAMemberEnumNamedOptions() {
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
    }

    @Test("@RawRepresentableOptions requires the Options enum to declare a raw type")
    func requiresTheOptionsEnumToDeclareARawType() {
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
    }

    @Test("@RawRepresentableOptions does not support conditional compilation in the Options enum")
    func doesNotSupportConditionalCompilationInTheOptionsEnum() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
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
    }

    @Test("@RawRepresentableOptions ignores other member enums")
    func ignoresOtherMemberEnums() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions works when struct already conforms to RawRepresentable")
    func worksWhenStructAlreadyConformsToRawRepresentable() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }
            """,
            conformances: [],
        )
    }

    @Test("@RawRepresentableOptions works when struct already conforms to Sendable")
    func worksWhenStructAlreadyConformsToSendable() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable {
            }
            """,
            conformances: ["RawRepresentable"],
        )
    }

    @Test("@RawRepresentableOptions provides CaseIterable conformance")
    func providesCaseIterableConformance() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions provides CaseIterable conformance when module qualified")
    func providesCaseIterableConformanceWhenModuleQualified() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions synthesized members have parent access")
    func synthesizedMembersHaveParentAccess() {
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

                public let rawValue: RawValue

                public init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                public init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions synthesized members have extension access")
    func synthesizedMembersHaveExtensionAccess() {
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

                    public let rawValue: RawValue

                    public init(rawValue: RawValue) {
                        self.rawValue = rawValue
                    }

                    public init?(option rawValue: RawValue) {
                        guard Options(rawValue: rawValue) != nil else {
                            return nil
                        }
                        self.rawValue = rawValue
                    }
                }
            }

            extension Outer.Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions synthesized members prefer explicit access over extension")
    func synthesizedMembersPreferExplicitAccessOverExtension() {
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

                    let rawValue: RawValue

                    init(rawValue: RawValue) {
                        self.rawValue = rawValue
                    }

                    init?(option rawValue: RawValue) {
                        guard Options(rawValue: rawValue) != nil else {
                            return nil
                        }
                        self.rawValue = rawValue
                    }
                }
            }

            extension Outer.Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions works when enum cases have raw values")
    func worksWhenEnumCasesHaveRawValues() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions works when enum cases are backticked")
    func worksWhenEnumCasesAreBackticked() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions repeats documentation and attributes of enum cases")
    func repeatsDocumentationAndAttributesOfEnumCases() {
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

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    guard Options(rawValue: rawValue) != nil else {
                        return nil
                    }
                    self.rawValue = rawValue
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }
}
#endif
