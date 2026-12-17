//
//  VariableDeclSyntax+Option.swift
//  RawRepresentableOptionsMacros
//
//  Created by Scott James Remnant on 12/16/26.
//

import SwiftSyntax

extension VariableDeclSyntax {
    /// The `@Option` attribute of the property, when written in source.
    var optionAttribute: AttributeSyntax? {
        attributes
            .compactMap { $0.as(AttributeSyntax.self) }
            .first { $0.attributeName.trimmedDescription == "Option" }
    }

    /// The name of the option, when the property is written as one.
    ///
    /// An option is a `static var` with a single name, and no initial value or accessors.
    var optionName: TokenSyntax? {
        guard modifiers.contains(where: { $0.name.tokenKind == .keyword(.static) }),
              bindingSpecifier.tokenKind == .keyword(.var),
              bindings.count == 1,
              let binding = bindings.first,
              binding.initializer == nil,
              binding.accessorBlock == nil
        else { return nil }

        return binding.pattern.as(IdentifierPatternSyntax.self)?.identifier
    }

    /// The raw value of the option, when the property is written as one.
    ///
    /// This is the argument of the `@Option` attribute written in source, otherwise the name of the property.
    var optionRawValue: ExprSyntax? {
        optionRawValue(attribute: optionAttribute)
    }

    /// Returns the raw value of the option, when the property is written as one.
    ///
    /// - Parameter attribute: The `@Option` attribute of the property.
    /// - Returns: The argument of `attribute`, otherwise the name of the property as a string literal.
    func optionRawValue(attribute: AttributeSyntax?) -> ExprSyntax? {
        guard let optionName else { return nil }
        if let argument = attribute?.arguments?.as(LabeledExprListSyntax.self)?.first {
            return argument.expression
        }

        // Backticks are not part of the name.
        let name = optionName.text
        let unescapedName = if name.hasPrefix("`") { String(name.dropFirst().dropLast()) } else { name }
        return ExprSyntax(StringLiteralExprSyntax(content: unescapedName))
    }
}
