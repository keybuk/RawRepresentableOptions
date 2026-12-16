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
        let access = declaration.modifiers.first(where: \.isAccessLevel)
            ?? context.lexicalContext.first?.as(ExtensionDeclSyntax.self)?.modifiers.first(where: \.isAccessLevel)

        // Only greater-than-internal access has to be repeated on the synthesized members.
        let accessModifiers = [access]
            .compactMap(\.self)
            .filter(\.isGreaterThanInternal)
            .map(\.trimmed)

        // Extract all the enum elements.
        let enumCaseDecls = enumDecl.memberBlock
            .members
            .compactMap { $0.decl.as(EnumCaseDeclSyntax.self) }
            .flatMap(\.elements)

        // Synthesize a static variable declaration for each enum element.
        var decls: [DeclSyntax] = enumCaseDecls
            .map { enumCaseDecl in
                VariableDeclSyntax(
                    modifiers: DeclModifierListSyntax(accessModifiers + [DeclModifierSyntax(name: .keyword(.static))]),
                    bindingSpecifier: .keyword(.let),
                ) {
                    PatternBindingListSyntax {
                        PatternBindingSyntax(
                            pattern: IdentifierPatternSyntax(identifier: enumCaseDecl.name.trimmed),
                            typeAnnotation: TypeAnnotationSyntax(type: IdentifierTypeSyntax(name: .identifier("Self"))),
                            initializer: InitializerClauseSyntax(
                                value: FunctionCallExprSyntax(
                                    calledExpression: DeclReferenceExprSyntax(baseName: .keyword(.Self)),
                                    leftParen: .leftParenToken(),
                                    rightParen: .rightParenToken(),
                                ) {
                                    LabeledExprListSyntax {
                                        LabeledExprSyntax(
                                            label: "rawValue",
                                            expression: ExprSyntax(
                                                "\(enumDecl.name.trimmed).\(enumCaseDecl.name.trimmed).rawValue",
                                            ),
                                        )
                                    }
                                },
                            ),
                        )
                    }
                }
            }
            .map(DeclSyntax.init)

        // Synthesize allCases if requested and not already provided.
        let isCaseIterable = declaration.inheritanceClause?
            .inheritedTypes
            .contains { ["CaseIterable", "Swift.CaseIterable"].contains($0.type.trimmedDescription) } ?? false
        let hasAllCases = declaration.memberBlock
            .members
            .contains { memberBlockItem in
                if let variableDecl = memberBlockItem.decl.as(VariableDeclSyntax.self),
                   variableDecl.modifiers.contains(where: { $0.name.tokenKind == .keyword(.static) }),
                   variableDecl.bindings.contains(where: {
                       $0.pattern.as(IdentifierPatternSyntax.self)?.identifier.trimmedDescription == "allCases"
                   })
                {
                    true
                } else {
                    false
                }
            }

        if isCaseIterable, !hasAllCases {
            let allCasesPropertyDecl = VariableDeclSyntax(
                modifiers: DeclModifierListSyntax(accessModifiers + [DeclModifierSyntax(name: .keyword(.static))]),
                bindingSpecifier: .keyword(.let),
            ) {
                PatternBindingListSyntax {
                    PatternBindingSyntax(
                        pattern: IdentifierPatternSyntax(identifier: .identifier("allCases")),
                        typeAnnotation: TypeAnnotationSyntax(
                            type: ArrayTypeSyntax(element: IdentifierTypeSyntax(name: .identifier("Self"))),
                        ),
                        initializer: InitializerClauseSyntax(value: ArrayExprSyntax(expressions: enumCaseDecls
                                .map { enumCaseDecl in
                                    ExprSyntax(".\(enumCaseDecl.name.trimmed)")
                                })),
                    )
                }
            }
            decls.append(DeclSyntax(allCasesPropertyDecl))
        }

        // RawValue typealias.
        let rawValueTypeAliasDecl = TypeAliasDeclSyntax(
            modifiers: DeclModifierListSyntax(accessModifiers),
            name: .identifier("RawValue"),
            initializer: TypeInitializerClauseSyntax(value: rawValueType),
        )
        decls.append(DeclSyntax(rawValueTypeAliasDecl))

        // rawValue property.
        let rawValuePropertyDecl = VariableDeclSyntax(
            modifiers: DeclModifierListSyntax(accessModifiers),
            bindingSpecifier: .keyword(.var),
        ) {
            PatternBindingListSyntax {
                PatternBindingSyntax(
                    pattern: IdentifierPatternSyntax(identifier: .identifier("rawValue")),
                    typeAnnotation: TypeAnnotationSyntax(type: IdentifierTypeSyntax(name: .identifier("RawValue"))),
                )
            }
        }
        decls.append(DeclSyntax(rawValuePropertyDecl))

        // RawRepresentable initalizer.
        let rawRepresentableInitDecl = InitializerDeclSyntax(
            modifiers: DeclModifierListSyntax(accessModifiers),
            signature: FunctionSignatureSyntax(parameterClause: FunctionParameterClauseSyntax(
                parameters: FunctionParameterListSyntax {
                    FunctionParameterSyntax(
                        firstName: .identifier("rawValue"),
                        type: IdentifierTypeSyntax(name: .identifier("RawValue")),
                    )
                },
            )),
        ) {
            "self.rawValue = rawValue"
        }
        decls.append(DeclSyntax(rawRepresentableInitDecl))

        return decls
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
        guard declaration.is(StructDeclSyntax.self), declaration.optionsEnumDecl?.rawValueType != nil else {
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
        case .keyword(.open), .keyword(.public), .keyword(.package): true
        case .keyword(.internal), .keyword(.fileprivate), .keyword(.private): true
        default: false
        }
    }

    /// Whether the modifier is an access level greater than the default.
    var isGreaterThanInternal: Bool {
        switch name.tokenKind {
        case .keyword(.open), .keyword(.public), .keyword(.package): true
        default: false
        }
    }
}

@main
struct RawRepresentableOptionsPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        RawRepresentableOptionsMacro.self,
    ]
}
