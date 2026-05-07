//
//  PokemonModels.swift
//  QuizDemo
//
//  Created by fei on 2026/5/7.
//

import Foundation

struct PokemonSpecies: Identifiable, Decodable, Hashable {
    let id: Int
    let name: String
    let captureRate: Int?
    let colorName: String?
    let pokemons: [Pokemon]

    var displayName: String {
        name.capitalized
    }

    var captureRateText: String {
        captureRate.map(String.init) ?? "Unknown"
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case captureRate = "capture_rate"
        case color = "pokemon_v2_pokemoncolor"
        case pokemons = "pokemon_v2_pokemons"
    }

    private struct ColorPayload: Decodable, Hashable {
        let name: String
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        captureRate = try container.decodeIfPresent(Int.self, forKey: .captureRate)
        colorName = try container.decodeIfPresent(ColorPayload.self, forKey: .color)?.name
        pokemons = try container.decode([Pokemon].self, forKey: .pokemons)
    }
}

struct Pokemon: Identifiable, Decodable, Hashable {
    let id: Int
    let name: String
    let abilities: [PokemonAbility]

    var displayName: String {
        name.capitalized
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case abilitySlots = "pokemon_v2_pokemonabilities"
    }

    private struct AbilitySlot: Decodable, Hashable {
        let pokemon_v2_ability: PokemonAbility
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        abilities = try container.decode([AbilitySlot].self, forKey: .abilitySlots).map(\.pokemon_v2_ability)
    }
}

struct PokemonAbility: Decodable, Hashable {
    let name: String

    var displayName: String {
        name.capitalized
    }
}

struct PokemonSpeciesSearchPage: Hashable {
    let species: [PokemonSpecies]
    let totalCount: Int
}
