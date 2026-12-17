//
//  OptionPropertyTests.swift
//  RawRepresentableOptions
//
//  Created by Scott James Remnant on 12/16/26.
//

import SwiftSyntaxMacrosGenericTestSupport
import Testing

#if canImport(RawRepresentableOptionsMacros)
@MainActor
struct OptionPropertyTests {
    @Test("@RawRepresentableOptions provides getters of static properties")
    func providesGettersOfStaticProperties() {
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                /// The Ring-bearer.
                static var frodo: Self
                static var bilbo: Self
            }
            """,
            expandedSource: """
            struct Test {
                /// The Ring-bearer.
                static var frodo: Self {
                    get {
                        .init(rawValue: "frodo")
                    }
                }
                static var bilbo: Self {
                    get {
                        .init(rawValue: "bilbo")
                    }
                }

                typealias RawValue = String

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    switch rawValue {
                    case "frodo", "bilbo":
                        self.rawValue = rawValue
                    default:
                        return nil
                    }
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions works when static properties name the struct")
    func worksWhenStaticPropertiesNameTheStruct() {
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                static var frodo: Test
            }
            """,
            expandedSource: """
            struct Test {
                static var frodo: Test {
                    get {
                        .init(rawValue: "frodo")
                    }
                }

                typealias RawValue = String

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    switch rawValue {
                    case "frodo":
                        self.rawValue = rawValue
                    default:
                        return nil
                    }
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions uses the raw value given by @Option")
    func usesTheRawValueGivenByOption() {
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                static var frodo: Self
                @Option("merry") static var meriadoc: Self
            }
            """,
            expandedSource: """
            struct Test {
                static var frodo: Self {
                    get {
                        .init(rawValue: "frodo")
                    }
                }
                static var meriadoc: Self {
                    get {
                        .init(rawValue: "merry")
                    }
                }

                typealias RawValue = String

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    switch rawValue {
                    case "frodo", "merry":
                        self.rawValue = rawValue
                    default:
                        return nil
                    }
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions uses the RawValue type alias of the struct")
    func usesTheRawValueTypeAliasOfTheStruct() {
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                typealias RawValue = Int

                @Option(1) static var one: Self
            }
            """,
            expandedSource: """
            struct Test {
                typealias RawValue = Int

                static var one: Self {
                    get {
                        .init(rawValue: 1)
                    }
                }

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    switch rawValue {
                    case 1:
                        self.rawValue = rawValue
                    default:
                        return nil
                    }
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions provides CaseIterable conformance for static properties")
    func providesCaseIterableConformanceForStaticProperties() {
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            public struct Test: CaseIterable {
                public static var frodo: Self
                public static var `pippin`: Self
            }
            """,
            expandedSource: """
            public struct Test: CaseIterable {
                public static var frodo: Self {
                    get {
                        .init(rawValue: "frodo")
                    }
                }
                public static var `pippin`: Self {
                    get {
                        .init(rawValue: "pippin")
                    }
                }

                public static let allCases: [Self] = [.frodo, .`pippin`]

                public typealias RawValue = String

                public let rawValue: RawValue

                public init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                public init?(option rawValue: RawValue) {
                    switch rawValue {
                    case "frodo", "pippin":
                        self.rawValue = rawValue
                    default:
                        return nil
                    }
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@RawRepresentableOptions ignores static properties with values")
    func ignoresStaticPropertiesWithValues() {
        assertMacroExpansion(
            """
            @RawRepresentableOptions
            struct Test {
                static var frodo: Self
                static let ringBearer: Self = .frodo
                static var gardener: Self { Self(rawValue: "sam") }
            }
            """,
            expandedSource: """
            struct Test {
                static var frodo: Self {
                    get {
                        .init(rawValue: "frodo")
                    }
                }
                static let ringBearer: Self = .frodo
                static var gardener: Self { Self(rawValue: "sam") }

                typealias RawValue = String

                let rawValue: RawValue

                init(rawValue: RawValue) {
                    self.rawValue = rawValue
                }

                init?(option rawValue: RawValue) {
                    switch rawValue {
                    case "frodo":
                        self.rawValue = rawValue
                    default:
                        return nil
                    }
                }
            }

            extension Test: RawRepresentable, Sendable {
            }
            """,
        )
    }

    @Test("@Option can only be applied to a static var with no initial value or accessors")
    func optionCanOnlyBeAppliedToAStaticVarWithNoInitialValueOrAccessors() {
        assertMacroExpansion(
            """
            struct Test {
                @Option var frodo: Self
            }
            """,
            expandedSource: """
            struct Test {
                var frodo: Self
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@Option can only be applied to a static var with no initial value or accessors",
                    line: 2,
                    column: 5,
                ),
            ],
        )
    }
}
#endif
