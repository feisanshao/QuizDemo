//
//  QuizSearchViewModel.swift
//  QuizDemo
//
//  Created by fei on 2026/5/7.
//

import Combine
import Foundation

@MainActor
final class QuizSearchViewModel: ObservableObject {
    @Published var query = ""
    @Published private(set) var results: [PokemonSpecies] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var currentPage = 1
    @Published private(set) var totalCount = 0
    @Published private(set) var hasSearched = false

    let pageSize = 10

    var canSearch: Bool {
        !trimmedQuery.isEmpty && !isLoading
    }

    var canGoToPreviousPage: Bool {
        currentPage > 1 && !isLoading
    }

    var canGoToNextPage: Bool {
        currentPage < totalPages && !isLoading
    }

    var totalPages: Int {
        max(1, Int(ceil(Double(totalCount) / Double(pageSize))))
    }

    private let client: PokemonAPIClient
    private var searchTask: Task<Void, Never>?

    init(client: PokemonAPIClient? = nil) {
        self.client = client ?? PokemonAPIClient()
    }

    deinit {
        searchTask?.cancel()
    }

    func search() {
        loadPage(1)
    }

    func goToPreviousPage() {
        guard canGoToPreviousPage else { return }
        loadPage(currentPage - 1)
    }

    func goToNextPage() {
        guard canGoToNextPage else { return }
        loadPage(currentPage + 1)
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func loadPage(_ page: Int) {
        let query = trimmedQuery

        guard !query.isEmpty else {
            searchTask?.cancel()
            results = []
            errorMessage = nil
            totalCount = 0
            currentPage = 1
            hasSearched = false
            return
        }

        searchTask?.cancel()
        isLoading = true
        errorMessage = nil
        hasSearched = true

        searchTask = Task {
            do {
                let response = try await client.searchSpecies(named: query, page: page, pageSize: pageSize)
                if Task.isCancelled {
                    return
                }

                results = response.species
                totalCount = response.totalCount
                currentPage = page
                isLoading = false
            } catch is CancellationError {
                return
            } catch {
                if Task.isCancelled {
                    return
                }

                results = []
                totalCount = 0
                currentPage = page
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }
}
