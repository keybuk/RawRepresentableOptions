# RawRepresentableOptions
![Build Status](https://img.shields.io/github/actions/workflow/status/keybuk/RawRepresentableOptions/swift.yml)

Swift macro for an open set of options with known values

An `enum` with a raw type can only hold the values it lists, so decoding fails for anything else.
`@RawRepresentableOptions` makes a `struct` that can hold any raw value, while still having a named static property
for each of the known ones.

```swift
import RawRepresentableOptions

@RawRepresentableOptions
struct Hobbit: CaseIterable, Codable, Hashable {
    private enum Options: String {
        case frodo
        case bilbo
        case meriadoc = "merry"
    }
}

let merry = Hobbit.meriadoc             // rawValue is "merry"
let pippin = Hobbit(rawValue: "pippin") // not a known option, still a valid value
let nobody = Hobbit(option: "pippin")   // nil, since only known options are accepted
```

The macro expands the struct to:

```swift
struct Hobbit: CaseIterable, Codable, Hashable {
    private enum Options: String {
        case frodo
        case bilbo
        case meriadoc = "merry"
    }

    static let frodo: Self = Self(rawValue: Options.frodo.rawValue)
    static let bilbo: Self = Self(rawValue: Options.bilbo.rawValue)
    static let meriadoc: Self = Self(rawValue: Options.meriadoc.rawValue)

    static let allCases: [Self] = [.frodo, .bilbo, .meriadoc]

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

extension Hobbit: RawRepresentable, Sendable {}
```

## Documenting Options

Documentation tools such as DocC do not see the static properties that the macro synthesizes from the enum.
To have each option documented, write the options as static properties with no value in place of the enum:

```swift
@RawRepresentableOptions
struct Hobbit: CaseIterable, Codable, Hashable {
    /// The Ring-bearer.
    static var frodo: Self

    /// The finder of the Ring.
    static var bilbo: Self

    /// Better known as Merry.
    @Option("merry") static var meriadoc: Self
}
```

The raw value of each option is the name of its property, unless given with `@Option`. The macro provides the
getter of each property, along with the same other members as for the enum.

## Adding RawRepresentableOptions as a Dependency

### Xcode

In Xcode, add RawRepresentableOptions with: `File` → `Add Package Dependencies…` and input the package URL:

https://github.com/keybuk/RawRepresentableOptions

### SwiftPM

To use the `RawRepresentableOptions` library in a SwiftPM project,
add the following line to the dependencies in your `Package.swift` file:

```swift
.package(url: "https://github.com/keybuk/RawRepresentableOptions", from: "0.2.0"),
```

Include `"RawRepresentableOptions"` as a dependency for your target:

```swift
.target(name: "<target>", dependencies: [
    "RawRepresentableOptions",
]),
```

RawRepresentableOptions requires Swift 6.1 or later.

## Usage

- The macro can only be applied to a `struct`, which must have a member `enum` named `Options` that declares a
  raw type. The enum can be `private`.
- The synthesized members have the access of the struct, including that of an enclosing `extension`.
- `allCases` is synthesized when the struct itself declares `CaseIterable`, and contains only the cases of
  `Options`. A conformance declared in a separate extension is not seen by the macro.
- `init(option:)` is a failable initializer that only accepts the raw value of a case of `Options`, and returns
  `nil` for any other.
- Documentation comments and attributes such as `@available` on a case are repeated on its static property.
- Conditional compilation (`#if`) is not supported inside `Options`.
- When the options are written as static properties, the raw type is `String` unless the struct declares a
  `RawValue` type alias, and each static `var` with no initial value or accessors is an option.
- Unlike an `enum`, the struct is not `Equatable` or `Hashable` unless declared, and a `switch` over it needs a
  `default` case.
