//
//  EndToEndTests.swift
//  RawRepresentableOptions
//
//  Created by Scott James Remnant on 12/15/26.
//

import Foundation
import RawRepresentableOptions
import Testing

@RawRepresentableOptions
struct Door: Hashable {
    /// The way there.
    static var `in`: Self

    /// The way back again.
    static var out: Self
}

@RawRepresentableOptions
struct Dwarf: CaseIterable, Codable, Hashable {
    /// Leader of the company.
    static var thorin: Self

    /// The youngest of the company.
    static var kili: Self

    /// Wearer of the white hood.
    @Option("balin son of fundin") static var balin: Self
}

@RawRepresentableOptions
struct Ring: Hashable {
    typealias RawValue = Int

    /// The One Ring.
    @Option(1) static var one: Self

    /// The rings of the Elves.
    @Option(3) static var elven: Self
}

@RawRepresentableOptions
struct Hobbit: CaseIterable, Codable, Hashable {
    private enum Options: String {
        case frodo
        case bilbo
        case meriadoc = "merry"
    }
}

struct EndToEndTests {
    @Test("Options have the raw values of the enum cases")
    func optionsHaveTheRawValuesOfTheEnumCases() {
        #expect(Hobbit.frodo.rawValue == "frodo")
        #expect(Hobbit.bilbo.rawValue == "bilbo")
        #expect(Hobbit.meriadoc.rawValue == "merry")
    }

    @Test("Raw value of an option equals the option")
    func rawValueOfAnOptionEqualsTheOption() {
        #expect(Hobbit(rawValue: "merry") == .meriadoc)
    }

    @Test("Raw value that is not an option is preserved")
    func rawValueThatIsNotAnOptionIsPreserved() {
        let hobbit = Hobbit(rawValue: "pippin")
        #expect(hobbit.rawValue == "pippin")
        #expect(!Hobbit.allCases.contains(hobbit))
    }

    @Test("Option initializer returns the option for its raw value")
    func optionInitializerReturnsTheOptionForItsRawValue() {
        #expect(Hobbit(option: "frodo") == .frodo)
        #expect(Hobbit(option: "merry") == .meriadoc)
    }

    @Test("Option initializer returns nil for a raw value that is not an option")
    func optionInitializerReturnsNilForARawValueThatIsNotAnOption() {
        #expect(Hobbit(option: "pippin") == nil)
        #expect(Hobbit(option: "meriadoc") == nil)
    }

    @Test("All cases are the options in order")
    func allCasesAreTheOptionsInOrder() {
        #expect(Hobbit.allCases == [.frodo, .bilbo, .meriadoc])
    }

    @Test("Codable as the raw value")
    func codableAsTheRawValue() throws {
        let json = #"["frodo","merry","pippin"]"#
        let hobbits = try JSONDecoder().decode([Hobbit].self, from: Data(json.utf8))
        #expect(hobbits == [.frodo, .meriadoc, Hobbit(rawValue: "pippin")])

        let data = try JSONEncoder().encode(hobbits)
        #expect(String(data: data, encoding: .utf8) == json)
    }

    @Test("Options written as properties have the raw values of their names")
    func optionsWrittenAsPropertiesHaveTheRawValuesOfTheirNames() {
        #expect(Dwarf.thorin.rawValue == "thorin")
        #expect(Dwarf.kili.rawValue == "kili")
    }

    @Test("Options written as properties with backticked names have the raw values of their names")
    func optionsWrittenAsPropertiesWithBacktickedNamesHaveTheRawValuesOfTheirNames() {
        #expect(Door.in.rawValue == "in")
        #expect(Door(option: "in") == .in)
    }

    @Test("Options written as properties have the raw values given")
    func optionsWrittenAsPropertiesHaveTheRawValuesGiven() {
        #expect(Dwarf.balin.rawValue == "balin son of fundin")
        #expect(Ring.one.rawValue == 1)
        #expect(Ring.elven.rawValue == 3)
    }

    @Test("Option initializer returns the option written as a property")
    func optionInitializerReturnsTheOptionWrittenAsAProperty() {
        #expect(Dwarf(option: "thorin") == .thorin)
        #expect(Dwarf(option: "balin son of fundin") == .balin)
        #expect(Ring(option: 3) == .elven)
    }

    @Test("Option initializer returns nil for a raw value that is not an option written as a property")
    func optionInitializerReturnsNilForARawValueThatIsNotAnOptionWrittenAsAProperty() {
        #expect(Dwarf(option: "balin") == nil)
        #expect(Dwarf(option: "gimli") == nil)
        #expect(Ring(option: 9) == nil)
    }

    @Test("All cases are the options written as properties in order")
    func allCasesAreTheOptionsWrittenAsPropertiesInOrder() {
        #expect(Dwarf.allCases == [.thorin, .kili, .balin])
    }
}
