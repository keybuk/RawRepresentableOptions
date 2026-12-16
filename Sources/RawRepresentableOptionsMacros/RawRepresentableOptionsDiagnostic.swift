//
//  RawRepresentableOptionsDiagnostic.swift
//  RawRepresentableOptions
//
//  Created by Scott James Remnant on 10/7/26.
//

import SwiftDiagnostics

enum RawRepresentableOptionsDiagnostic {
    case onlyApplicableToStruct
    case requiresMemberEnum
    case requiresEnumRawValueType
    case unsupportedConditionalCompilation
}

extension RawRepresentableOptionsDiagnostic: DiagnosticMessage {
    var message: String {
        switch self {
        case .onlyApplicableToStruct: "@RawRepresentableOptions can only be applied to a struct"
        case .requiresMemberEnum: "@RawRepresentableOptions requires a member enum named Options"
        case .requiresEnumRawValueType: "@RawRepresentableOptions requires the Options enum to declare a raw type"
        case .unsupportedConditionalCompilation:
            "@RawRepresentableOptions does not support conditional compilation in the Options enum"
        }
    }

    var severity: DiagnosticSeverity {
        switch self {
        case .onlyApplicableToStruct: .error
        case .requiresMemberEnum: .error
        case .requiresEnumRawValueType: .error
        case .unsupportedConditionalCompilation: .error
        }
    }

    var diagnosticID: MessageID {
        MessageID(domain: "RawRepresentableOptions", id: "RawRepresentableOptions.\(self)")
    }
}
