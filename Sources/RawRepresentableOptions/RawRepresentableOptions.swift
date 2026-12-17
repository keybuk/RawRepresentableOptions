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
///
/// ## Options as static properties
///
/// Documentation tools do not see the static properties that the macro synthesizes from the enum. The options can
/// instead be written as static properties with no value, which are documented as any other property:
///
/// ```swift
/// @RawRepresentableOptions
/// struct Hobbit: CaseIterable, Hashable {
///     /// The Ring-bearer.
///     static var frodo: Self
///
///     /// The finder of the Ring.
///     static var bilbo: Self
///
///     /// Better known as Merry.
///     @Option("merry") static var meriadoc: Self
/// }
/// ```
///
/// The raw value of each option is its name, unless given by ``Option(_:)``. The raw type is `String`, unless the
/// struct declares a `RawValue` type alias.
@attached(extension, conformances: RawRepresentable, Sendable)
@attached(memberAttribute)
@attached(member, names: named(RawValue), named(rawValue), named(`init`), named(allCases), arbitrary)
public macro RawRepresentableOptions() = #externalMacro(
    module: "RawRepresentableOptionsMacros",
    type: "RawRepresentableOptionsMacro",
)

/// A macro that makes a static property an option, with a raw value of its name.
///
/// `@RawRepresentableOptions` attaches this macro to each static property of the struct that has no value, so it
/// does not need to be written.
@attached(accessor)
public macro Option() = #externalMacro(
    module: "RawRepresentableOptionsMacros",
    type: "OptionMacro",
)

/// A macro that makes a static property an option, with the given raw value.
///
/// ```swift
/// @Option("merry") static var meriadoc: Self
/// ```
///
/// - Parameter rawValue: The raw value of the option.
@attached(accessor)
public macro Option<RawValue>(_ rawValue: RawValue) = #externalMacro(
    module: "RawRepresentableOptionsMacros",
    type: "OptionMacro",
)
