//
//  RawRepresentableOptions.swift
//  RawRepresentableOptions
//
//  Created by Scott James Remnant on 10/7/26.
//

/// A macro that makes a struct an open set of options, with those listed by its member `Options` enum.
///
/// The struct becomes `RawRepresentable` and `Sendable` with the raw type of the enum, and receives a static
/// property for each enum case. Unlike an enum, any other raw value is still a valid value of the struct.
///
/// ```swift
/// @RawRepresentableOptions
/// struct Hobbit: CaseIterable, Hashable {
///     private enum Options: String {
///         case frodo
///         case bilbo
///         case meriadoc = "merry"
///     }
/// }
///
/// let merry = Hobbit.meriadoc
/// let pippin = Hobbit(rawValue: "pippin")
/// ```
///
/// The failable `init(option:)` only accepts the raw value of an enum case, and returns `nil` for any other:
///
/// ```swift
/// let frodo = Hobbit(option: "frodo")
/// let nobody = Hobbit(option: "pippin")
/// ```
///
/// `allCases` is provided when the struct declares conformance to `CaseIterable`, and contains only the cases of
/// the enum. Documentation comments and attributes of each enum case are repeated on its static property.
@attached(extension, conformances: RawRepresentable, Sendable)
@attached(member, names: named(RawValue), named(rawValue), named(`init`), named(allCases), arbitrary)
public macro RawRepresentableOptions() = #externalMacro(
    module: "RawRepresentableOptionsMacros",
    type: "RawRepresentableOptionsMacro",
)
