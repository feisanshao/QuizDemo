//
//  PokemonAPIClient.swift
//  QuizDemo
//
//  Created by fei on 2026/5/7.
//

import Foundation

struct PokemonAPIClient {
    let session: URLSession
    let endpoint: URL

    init(
        session: URLSession = .shared,
        endpoint: URL = URL(string: "https://beta.pokeapi.co/graphql/v1beta")!
    ) {
        self.session = session
        self.endpoint = endpoint
    }

    func searchSpecies(named query: String, page: Int, pageSize: Int) async throws -> PokemonSpeciesSearchPage {
        let request = try makeSearchRequest(for: query, page: page, pageSize: pageSize)
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, 200..<300 ~= httpResponse.statusCode else {
            throw PokemonAPIError.invalidResponse
        }

        return try parseSearchResponse(data)
    }

    func makeSearchRequest(for query: String, page: Int, pageSize: Int) throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            GraphQLRequest(
                query: Self.searchQuery,
                variables: Variables(
                    pattern: "%\(query)%",
                    limit: pageSize,
                    offset: max(0, page - 1) * pageSize
                )
            )
        )
        return request
    }

    func parseSearchResponse(_ data: Data) throws -> PokemonSpeciesSearchPage {
        let payload = try JSONDecoder().decode(GraphQLResponse.self, from: data)

        if let message = payload.errors?.first?.message {
            throw PokemonAPIError.server(message)
        }

        guard let data = payload.data else {
            throw PokemonAPIError.invalidResponse
        }

        return PokemonSpeciesSearchPage(
            species: data.species,
            totalCount: data.aggregate.aggregate.count
        )
    }
}

extension PokemonAPIClient {
    struct Variables: Codable, Equatable {
        let pattern: String
        let limit: Int
        let offset: Int
    }

    struct GraphQLRequest: Encodable {
        let query: String
        let variables: Variables
    }

    private struct GraphQLResponse: Decodable {
        let data: DataPayload?
        let errors: [GraphQLError]?
    }

    private struct GraphQLError: Decodable {
        let message: String
    }

    private struct DataPayload: Decodable {
        let species: [PokemonSpecies]
        let aggregate: AggregatePayload

        private enum CodingKeys: String, CodingKey {
            case species = "pokemon_v2_pokemonspecies"
            case aggregate = "pokemon_v2_pokemonspecies_aggregate"
        }
    }

    private struct AggregatePayload: Decodable {
        let aggregate: CountPayload
    }

    private struct CountPayload: Decodable {
        let count: Int
    }

    static let searchQuery = """
    query SearchPokemonSpecies($pattern: String!, $limit: Int!, $offset: Int!) {
      pokemon_v2_pokemonspecies(
        where: {name: {_ilike: $pattern}}
        order_by: {id: asc}
        limit: $limit
        offset: $offset
      ) {
        id
        name
        capture_rate
        pokemon_v2_pokemoncolor {
          name
        }
        pokemon_v2_pokemons(order_by: {id: asc}) {
          id
          name
          pokemon_v2_pokemonabilities(order_by: {slot: asc}) {
            pokemon_v2_ability {
              name
            }
          }
        }
      }
      pokemon_v2_pokemonspecies_aggregate(where: {name: {_ilike: $pattern}}) {
        aggregate {
          count
        }
      }
    }
    """
}

enum PokemonAPIError: LocalizedError {
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The Pokémon service returned an invalid response."
        case .server(let message):
            return message
        }
    }
}
