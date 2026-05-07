//
//  QuizDemoTests.swift
//  QuizDemoTests
//
//  Created by fei on 2026/5/7.
//

import Foundation
import Testing
@testable import QuizDemo

struct QuizDemoTests {

    @Test func makeSearchRequestUsesFuzzyPatternAndPagination() throws {
        let client = PokemonAPIClient()

        let request = try client.makeSearchRequest(for: "saur", page: 2, pageSize: 10)

        let body = try #require(request.httpBody)
        let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let variables = try #require(json["variables"] as? [String: Any])

        #expect(request.httpMethod == "POST")
        #expect(variables["pattern"] as? String == "%saur%")
        #expect(variables["limit"] as? Int == 10)
        #expect(variables["offset"] as? Int == 10)
    }

    @Test func parseSearchResponseMapsSpeciesAndAbilities() throws {
        let client = PokemonAPIClient()
        let data = Data(
            """
            {
              "data": {
                "pokemon_v2_pokemonspecies": [
                  {
                    "id": 1,
                    "name": "bulbasaur",
                    "capture_rate": 45,
                    "pokemon_v2_pokemoncolor": {
                      "name": "green"
                    },
                    "pokemon_v2_pokemons": [
                      {
                        "id": 1,
                        "name": "bulbasaur",
                        "pokemon_v2_pokemonabilities": [
                          {
                            "pokemon_v2_ability": {
                              "name": "overgrow"
                            }
                          },
                          {
                            "pokemon_v2_ability": {
                              "name": "chlorophyll"
                            }
                          }
                        ]
                      }
                    ]
                  }
                ],
                "pokemon_v2_pokemonspecies_aggregate": {
                  "aggregate": {
                    "count": 3
                  }
                }
              }
            }
            """.utf8
        )

        let page = try client.parseSearchResponse(data)
        let firstSpecies = try #require(page.species.first)
        let firstPokemon = try #require(firstSpecies.pokemons.first)

        #expect(page.totalCount == 3)
        #expect(firstSpecies.name == "bulbasaur")
        #expect(firstSpecies.colorName == "green")
        #expect(firstPokemon.abilities.map { $0.name } == ["overgrow", "chlorophyll"])
    }

}
