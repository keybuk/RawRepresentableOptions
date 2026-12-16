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
}
