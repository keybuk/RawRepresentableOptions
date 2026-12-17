//
//  RawRepresentableOptionsDiagnostic.swift
//  RawRepresentableOptionsMacros
//
//  Created by Scott James Remnant on 10/7/26.
//

import SwiftDiagnostics

enum RawRepresentableOptionsDiagnostic {
    case onlyApplicableToStaticProperty
    case onlyApplicableToStruct
    case requiresEnumRawValueType
    case requiresMemberEnum
    case unsupportedConditionalCompilation
}

extension RawRepresentableOptionsDiagnostic: DiagnosticMessage {
    var message: String {
        switch self {
        case .onlyApplicableToStaticProperty:
            "@Option can only be applied to a static var with no initial value or accessors"
        case .onlyApplicableToStruct: "@RawRepresentableOptions can only be applied to a struct"
        case .requiresEnumRawValueType: "@RawRepresentableOptions requires the Options enum to declare a raw type"
        case .requiresMemberEnum: "@RawRepresentableOptions requires a member enum named Options"
        case .unsupportedConditionalCompilation:
            "@RawRepresentableOptions does not support conditional compilation in the Options enum"
        }
    }

    var severity: DiagnosticSeverity {
        .error
    }

    var diagnosticID: MessageID {
        MessageID(domain: "RawRepresentableOptions", id: "\(self)")
    }
}
