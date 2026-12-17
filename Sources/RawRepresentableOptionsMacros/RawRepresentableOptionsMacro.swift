//
//  RawRepresentableOptionsMacro.swift
//  RawRepresentableOptionsMacros
//
//  Created by Scott James Remnant on 10/7/26.
//

import SwiftCompilerPlugin
import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public enum RawRepresentableOptionsMacro {}

extension RawRepresentableOptionsMacro: MemberMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext,
    ) throws -> [DeclSyntax] {
        // Make sure that @RawRepresentableOptions is applied to a struct.
        guard declaration.is(StructDeclSyntax.self) else {
            context.diagnose(Diagnostic(node: node, message: RawRepresentableOptionsDiagnostic.onlyApplicableToStruct))
            return []
        }

        // Options written as static properties replace the Options enum.
        if declaration.optionsEnumDecl == nil, !declaration.optionVariableDecls.isEmpty {
            return propertyOptionsExpansion(providingMembersOf: declaration, in: context)
        }

        // Find the Options enum member.
        guard let enumDecl = declaration.optionsEnumDecl else {
            context.diagnose(Diagnostic(node: node, message: RawRepresentableOptionsDiagnostic.requiresMemberEnum))
            return []
        }

        // Extract RawValue type.
        guard let rawValueType = enumDecl.rawValueType else {
            context.diagnose(Diagnostic(
                node: enumDecl.name,
                message: RawRepresentableOptionsDiagnostic.requiresEnumRawValueType,
            ))
            return []
        }

        // Conditionally compiled cases cannot be repeated in the synthesized members.
        for ifConfigDecl in enumDecl.memberBlock.members.compactMap({ $0.decl.as(IfConfigDeclSyntax.self) }) {
            context.diagnose(Diagnostic(
                node: ifConfigDecl,
                message: RawRepresentableOptionsDiagnostic.unsupportedConditionalCompilation,
            ))
        }

        // Extract the access modifier, inheriting that of an enclosing extension when not explicit.
        let accessModifier = declaration.modifiers.first(where: \.isAccessLevel)
            ?? context.lexicalContext.first?.as(ExtensionDeclSyntax.self)?.modifiers.first(where: \.isAccessLevel)

        // Only greater-than-internal access has to be repeated on the synthesized members.
        let access = accessModifier.flatMap { $0.isGreaterThanInternal ? "\($0.name.text) " : nil } ?? ""

        // Extract all the enum elements.
        let enumCaseDecls = enumDecl.memberBlock
            .members
            .compactMap { $0.decl.as(EnumCaseDeclSyntax.self) }
        let enumCaseElements = enumCaseDecls.flatMap(\.elements)

        // Synthesize a static constant for each enum element, with the documentation and attributes of its case.
        let options = enumDecl.name.trimmed
        var decls = enumCaseDecls.flatMap { enumCaseDecl in
            let documentation = enumCaseDecl.leadingTrivia
                .pieces
                .filter(\.isDocumentation)
                .map { Trivia(pieces: [$0, .newlines(1)]).description }
            let attributes = enumCaseDecl.attributes.map { "\($0.trimmedDescription)\n" }
            let prefix = (documentation + attributes).joined()

            return enumCaseDecl.elements.map { element -> DeclSyntax in
                let name = element.name.trimmed
                return """
                \(raw: prefix)\(raw: access)static let \(name): Self = Self(rawValue: \(options).\(name).rawValue)
                """
            }
        }

        // Synthesize allCases if requested and not already provided.
        if declaration.isCaseIterable, !declaration.hasAllCases {
            let allCases = enumCaseElements
                .map { ".\($0.name.trimmed)" }
                .joined(separator: ", ")
            decls.append("\(raw: access)static let allCases: [Self] = [\(raw: allCases)]")
        }

        // Synthesize the RawRepresentable requirements.
        decls += [
            "\(raw: access)typealias RawValue = \(rawValueType.trimmed)",
            "\(raw: access)let rawValue: RawValue",
            """
            \(raw: access)init(rawValue: RawValue) {
                self.rawValue = rawValue
            }
            """,
        ]

        // Synthesize the failable initializer that only accepts the raw values of the enum elements.
        decls.append(
            """
            \(raw: access)init?(option rawValue: RawValue) {
                guard \(options)(rawValue: rawValue) != nil else {
                    return nil
                }
                self.rawValue = rawValue
            }
            """,
        )

        return decls
    }
}

extension RawRepresentableOptionsMacro {
    /// Returns the members of a struct that writes its options as static properties.
    ///
    /// The static properties themselves receive their accessors from `@Option`, which is attached to each by the
    /// member attribute macro.
    ///
    /// - Parameters:
    ///   - declaration: The struct that the macro is attached to.
    ///   - context: The context of the macro expansion.
    /// - Returns: The synthesized `allCases`, `RawRepresentable` requirements, and `init(option:)`.
    private static func propertyOptionsExpansion(
        providingMembersOf declaration: some DeclGroupSyntax,
        in context: some MacroExpansionContext,
    ) -> [DeclSyntax] {
        // Extract the access modifier, inheriting that of an enclosing extension when not explicit.
        let accessModifier = declaration.modifiers.first(where: \.isAccessLevel)
            ?? context.lexicalContext.first?.as(ExtensionDeclSyntax.self)?.modifiers.first(where: \.isAccessLevel)

        // Only greater-than-internal access has to be repeated on the synthesized members.
        let access = accessModifier.flatMap { $0.isGreaterThanInternal ? "\($0.name.text) " : nil } ?? ""

        // Synthesize allCases if requested and not already provided.
        let optionDecls = declaration.optionVariableDecls
        var decls: [DeclSyntax] = []
        if declaration.isCaseIterable, !declaration.hasAllCases {
            let allCases = optionDecls
                .compactMap { $0.optionName.map { ".\($0.trimmed)" } }
                .joined(separator: ", ")
            decls.append("\(raw: access)static let allCases: [Self] = [\(raw: allCases)]")
        }

        // Synthesize the RawRepresentable requirements, with a raw type of String unless the struct declares one.
        if !declaration.hasRawValueTypeAlias {
            decls.append("\(raw: access)typealias RawValue = String")
        }
        decls += [
            "\(raw: access)let rawValue: RawValue",
            """
            \(raw: access)init(rawValue: RawValue) {
                self.rawValue = rawValue
            }
            """,
        ]

        // Synthesize the failable initializer that only accepts the raw values of the options.
        let rawValues = optionDecls
            .compactMap { $0.optionRawValue?.trimmedDescription }
            .joined(separator: ", ")
        decls.append(
            """
            \(raw: access)init?(option rawValue: RawValue) {
                switch rawValue {
                case \(raw: rawValues):
                    self.rawValue = rawValue
                default:
                    return nil
                }
            }
            """,
        )

        return decls
    }
}

extension RawRepresentableOptionsMacro: MemberAttributeMacro {
    public static func expansion(
        of _: AttributeSyntax,
        attachedTo declaration: some DeclGroupSyntax,
        providingAttributesFor member: some DeclSyntaxProtocol,
        in _: some MacroExpansionContext,
    ) throws -> [AttributeSyntax] {
        // Options are only written as static properties when there is no Options enum.
        guard declaration.is(StructDeclSyntax.self), declaration.optionsEnumDecl == nil else { return [] }

        // Attach @Option to each option that does not already have it.
        guard let variableDecl = member.as(VariableDeclSyntax.self),
              variableDecl.optionName != nil,
              variableDecl.optionAttribute == nil
        else { return [] }

        return [AttributeSyntax(attributeName: IdentifierTypeSyntax(name: .identifier("Option")))]
    }
}

extension RawRepresentableOptionsMacro: ExtensionMacro {
    public static func expansion(
        of _: AttributeSyntax,
        attachedTo declaration: some DeclGroupSyntax,
        providingExtensionsOf type: some TypeSyntaxProtocol,
        conformingTo protocols: [TypeSyntax],
        in _: some MacroExpansionContext,
    ) throws -> [ExtensionDeclSyntax] {
        // Make sure that the members were synthesized, the member macro diagnoses when they were not.
        guard declaration.is(StructDeclSyntax.self),
              declaration.optionsEnumDecl?.rawValueType != nil
              || (declaration.optionsEnumDecl == nil && !declaration.optionVariableDecls.isEmpty)
        else {
            return []
        }

        // Add the conformances that the struct does not already have.
        guard !protocols.isEmpty else { return [] }
        let conformances = protocols.map(\.trimmedDescription).joined(separator: ", ")

        return try [
            ExtensionDeclSyntax("extension \(type.trimmed): \(raw: conformances)") {},
        ]
    }
}

private extension DeclGroupSyntax {
    /// Whether the declaration already has a static `allCases` member.
    var hasAllCases: Bool {
        memberBlock
            .members
            .compactMap { $0.decl.as(VariableDeclSyntax.self) }
            .filter { variableDecl in variableDecl.modifiers.contains { $0.name.tokenKind == .keyword(.static) } }
            .flatMap(\.bindings)
            .contains { $0.pattern.as(IdentifierPatternSyntax.self)?.identifier.text == "allCases" }
    }

    /// Whether the declaration already has a `RawValue` type alias.
    var hasRawValueTypeAlias: Bool {
        memberBlock
            .members
            .compactMap { $0.decl.as(TypeAliasDeclSyntax.self) }
            .contains { $0.name.text == "RawValue" }
    }

    /// Whether the declaration itself declares conformance to `CaseIterable`.
    var isCaseIterable: Bool {
        inheritanceClause?
            .inheritedTypes
            .contains { ["CaseIterable", "Swift.CaseIterable"].contains($0.type.trimmedDescription) } ?? false
    }

    /// The member static properties that are written as options.
    var optionVariableDecls: [VariableDeclSyntax] {
        memberBlock
            .members
            .compactMap { $0.decl.as(VariableDeclSyntax.self) }
            .filter { $0.optionName != nil }
    }

    /// The member enum named `Options`.
    var optionsEnumDecl: EnumDeclSyntax? {
        memberBlock
            .members
            .compactMap { $0.decl.as(EnumDeclSyntax.self) }
            .first { $0.name.text == "Options" }
    }
}

private extension EnumDeclSyntax {
    /// The raw type of the enum, which Swift requires to be first in the inheritance clause.
    var rawValueType: TypeSyntax? {
        inheritanceClause?.inheritedTypes.first?.type
    }
}

private extension DeclModifierSyntax {
    /// Whether the modifier is an access level.
    var isAccessLevel: Bool {
        switch name.tokenKind {
        case .keyword(.public), .keyword(.package): true
        case .keyword(.internal), .keyword(.fileprivate), .keyword(.private): true
        default: false
        }
    }

    /// Whether the modifier is an access level greater than the default.
    var isGreaterThanInternal: Bool {
        switch name.tokenKind {
        case .keyword(.public), .keyword(.package): true
        default: false
        }
    }
}

private extension TriviaPiece {
    /// Whether the piece is a documentation comment.
    var isDocumentation: Bool {
        switch self {
        case .docLineComment, .docBlockComment: true
        default: false
        }
    }
}

@main
struct RawRepresentableOptionsPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        OptionMacro.self,
        RawRepresentableOptionsMacro.self,
    ]
}
