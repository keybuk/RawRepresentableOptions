//
//  OptionMacro.swift
//  RawRepresentableOptionsMacros
//
//  Created by Scott James Remnant on 12/16/26.
//

import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// Implementation of the `@Option` macro, which makes a static property an option of its type.
///
/// The property is written with no initial value or accessors, and the macro provides its getter:
///
/// ```swift
/// @Option("merry") static var meriadoc: Self
/// ```
///
/// expands to:
///
/// ```swift
/// static var meriadoc: Self {
///     get {
///         .init(rawValue: "merry")
///     }
/// }
/// ```
///
/// The raw value is the argument of the attribute, otherwise the name of the property.
public enum OptionMacro {}

extension OptionMacro: AccessorMacro {
    /// Returns the getter of a static property that is written as an option.
    ///
    /// - Parameters:
    ///   - node: The `@Option` attribute, with the raw value of the option as its argument, if any.
    ///   - declaration: The static property that the attribute is attached to.
    ///   - context: The context of the macro expansion, which receives a diagnostic when `declaration` cannot be
    ///     an option.
    /// - Returns: The getter, which initializes the type of the property with the raw value of the option.
    public static func expansion(
        of node: AttributeSyntax,
        providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext,
    ) throws -> [AccessorDeclSyntax] {
        // Make sure that @Option is applied to a static property that can receive a getter.
        guard let variableDecl = declaration.as(VariableDeclSyntax.self),
              let rawValue = variableDecl.optionRawValue(attribute: node)
        else {
            context.diagnose(Diagnostic(
                node: node,
                message: RawRepresentableOptionsDiagnostic.onlyApplicableToStaticProperty,
            ))
            return []
        }

        return [
            """
            get {
                .init(rawValue: \(rawValue.trimmed))
            }
            """,
        ]
    }
}
