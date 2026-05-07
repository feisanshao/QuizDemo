//
//  ContentView.swift
//  QuizDemo
//
//  Created by fei on 2026/5/7.
//

import SwiftUI

struct ContentView: View {
    @AppStorage("hasSeenWelcomeSplash") private var hasSeenWelcomeSplash = false
    @StateObject private var viewModel = QuizSearchViewModel()
    @State private var showWelcomeSplash = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                searchControls

                if viewModel.isLoading {
                    loadingState
                } else if let errorMessage = viewModel.errorMessage {
                    messageCard(
                        title: "Search failed",
                        message: errorMessage,
                        systemImage: "wifi.exclamationmark"
                    )
                } else if viewModel.hasSearched {
                    if viewModel.results.isEmpty {
                        messageCard(
                            title: "No Pokémon species found",
                            message: "Try another keyword such as pikachu or saur.",
                            systemImage: "magnifyingglass"
                        )
                    } else {
                        resultsList
                    }
                } else {
                    messageCard(
                        title: "Search Pokémon species",
                        message: "Enter a species name, then open any Pokémon to view its abilities.",
                        systemImage: "sparkles.magnifyingglass"
                    )
                }

                if viewModel.totalPages > 1 {
                    paginationControls
                }
            }
            .padding()
            .navigationTitle("Pokémon Search")
            .navigationDestination(for: Pokemon.self) { pokemon in
                PokemonDetailView(pokemon: pokemon)
            }
        }
        .task {
            if !hasSeenWelcomeSplash {
                showWelcomeSplash = true
            }
        }
        .fullScreenCover(isPresented: $showWelcomeSplash) {
            WelcomeSplashView {
                hasSeenWelcomeSplash = true
                showWelcomeSplash = false
            }
        }
    }

    private var searchControls: some View {
        HStack(spacing: 12) {
            TextField("Search species name", text: $viewModel.query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
                .submitLabel(.search)
                .onSubmit {
                    viewModel.search()
                }

            Button("Search") {
                viewModel.search()
            }
            .buttonStyle(.borderedProminent)
            .disabled(!viewModel.canSearch)
        }
    }

    private var loadingState: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.blue)

            ProgressView("Searching Pokémon...")
                .progressViewStyle(.circular)
        }
        .frame(maxWidth: .infinity, minHeight: 220)
    }

    private var resultsList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                HStack {
                    Text("Showing \(viewModel.results.count) of \(viewModel.totalCount) result(s)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                }

                ForEach(viewModel.results) { species in
                    PokemonSpeciesCard(species: species)
                }
            }
        }
    }

    private var paginationControls: some View {
        HStack {
            Button("Previous") {
                viewModel.goToPreviousPage()
            }
            .buttonStyle(.bordered)
            .disabled(!viewModel.canGoToPreviousPage)

            Spacer()

            Text("Page \(viewModel.currentPage) / \(viewModel.totalPages)")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Button("Next") {
                viewModel.goToNextPage()
            }
            .buttonStyle(.bordered)
            .disabled(!viewModel.canGoToNextPage)
        }
    }

    private func messageCard(title: String, message: String, systemImage: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 42))
                .foregroundStyle(.blue)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 220)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct PokemonSpeciesCard: View {
    let species: PokemonSpecies

    var body: some View {
        let palette = PokemonColorPalette(name: species.colorName)

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(species.displayName)
                        .font(.headline)
                    Text("Capture rate: \(species.captureRateText)")
                        .font(.subheadline)
                }

                Spacer()

                if let colorName = species.colorName {
                    Text(colorName.capitalized)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(palette.foreground.opacity(0.18))
                        .clipShape(Capsule())
                }
            }

            if species.pokemons.isEmpty {
                Text("No Pokémon entries returned for this species.")
                    .font(.subheadline)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Pokémon")
                        .font(.subheadline.weight(.semibold))

                    ForEach(species.pokemons) { pokemon in
                        NavigationLink(value: pokemon) {
                            HStack {
                                Text(pokemon.displayName)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.bold))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(palette.foreground.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .foregroundStyle(palette.foreground)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(palette.background)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct PokemonDetailView: View {
    let pokemon: Pokemon
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                Text(pokemon.displayName)
                    .font(.title2.weight(.bold))
            }

            Section("Abilities") {
                if pokemon.abilities.isEmpty {
                    Text("No abilities returned.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(pokemon.abilities, id: \.name) { ability in
                        Text(ability.displayName)
                    }
                }
            }
        }
        .navigationTitle(pokemon.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Back to Search") {
                    dismiss()
                }
            }
        }
    }
}

private struct WelcomeSplashView: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "bolt.heart.fill")
                .font(.system(size: 70))
                .foregroundStyle(.yellow, .red)

            VStack(spacing: 10) {
                Text("Welcome to iOS Quiz Demo")
                    .font(.largeTitle.weight(.bold))
                    .multilineTextAlignment(.center)

                Text("Search Pokémon species, inspect results, and open a detail page with abilities.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            Button("Start Exploring") {
                onContinue()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(24)
        .background(
            LinearGradient(
                colors: [Color.yellow.opacity(0.24), Color.blue.opacity(0.18), Color.white],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
}

private struct PokemonColorPalette {
    let background: Color
    let foreground: Color

    init(name: String?) {
        switch name?.lowercased() {
        case "black":
            background = .black.opacity(0.88)
            foreground = .white
        case "blue":
            background = .blue.opacity(0.85)
            foreground = .white
        case "brown":
            background = Color(red: 0.54, green: 0.36, blue: 0.22)
            foreground = .white
        case "gray":
            background = .gray.opacity(0.85)
            foreground = .white
        case "green":
            background = .green.opacity(0.8)
            foreground = .white
        case "pink":
            background = .pink.opacity(0.7)
            foreground = .primary
        case "purple":
            background = .purple.opacity(0.8)
            foreground = .white
        case "red":
            background = .red.opacity(0.8)
            foreground = .white
        case "white":
            background = .white
            foreground = .primary
        case "yellow":
            background = .yellow.opacity(0.75)
            foreground = .primary
        default:
            background = Color(.secondarySystemBackground)
            foreground = .primary
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
