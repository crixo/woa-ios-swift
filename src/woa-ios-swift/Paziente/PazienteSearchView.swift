import Foundation
import Observation
import SwiftUI
import os

struct PazienteSearchView: View {
    @EnvironmentObject private var auth: AuthenticationSession
    @State private var viewModel: PazienteSearchViewModel
    @State private var showingPatientForm = false
    @State private var pendingCreatedNotice = false
    @State private var createdNoticeExpiration: Date?
    @State private var searchRevision = 0
    private let service: PazienteService

    init(service: PazienteService) {
        self.service = service
        _viewModel = State(initialValue: PazienteSearchViewModel(service: service))
    }

    var body: some View {
        VStack {
            TextField(
                "paziente.search.placeholder",
                text: Binding(
                    get: { viewModel.searchText },
                    set: { viewModel.setSearchText($0) }
                )
            )
            .textFieldStyle(.roundedBorder)
            .accessibilityIdentifier("patient.search.query")
            .submitLabel(.search)
            .padding(.horizontal)

            List {
                if createdNoticeExpiration != nil {
                    HStack {
                        Text("paziente.form.created")
                        Spacer()
                        Button("common.ok") {
                            createdNoticeExpiration = nil
                        }
                    }
                }
                if viewModel.isLoading {
                    ProgressView("paziente.search.loading")
                } else if viewModel.searchText.isEmpty {
                    Text("paziente.search.prompt")
                } else if viewModel.patients.isEmpty {
                    Text("paziente.search.empty")
                } else {
                    ForEach(viewModel.patients) { patient in
                        NavigationLink {
                            PazienteDetailView(service: service, patientID: patient.id)
                        } label: {
                            patientRow(patient)
                        }
                        .accessibilityIdentifier("patient.search.result.\(patient.id)")
                    }
                }
            }
            .listStyle(.plain)
        }
        .navigationTitle("paziente.search.title")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("auth.signOut", role: .destructive) {
                    Task { await auth.signOut() }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    createdNoticeExpiration = nil
                    showingPatientForm = true
                } label: {
                    Label("paziente.search.create", systemImage: "plus")
                }
            }
        }
        .navigationDestination(isPresented: $showingPatientForm) {
            PazienteFormView(service: service) { _ in
                if showingPatientForm {
                    pendingCreatedNotice = true
                } else {
                    completePatientCreation()
                }
            }
        }
        .onChange(of: showingPatientForm) { _, isPresented in
            if !isPresented && pendingCreatedNotice {
                completePatientCreation()
            }
        }
        .alert(
            "common.error",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
            }
        }
        .task(id: createdNoticeExpiration) {
            guard let expiration = createdNoticeExpiration else { return }
            let remaining = expiration.timeIntervalSinceNow
            do {
                if remaining > 0 {
                    try await Task.sleep(for: .seconds(remaining))
                }
            } catch is CancellationError {
                return
            } catch {
                AppLogger.patients.error("Creation notice timer failed")
            }
            guard !Task.isCancelled, createdNoticeExpiration == expiration else { return }
            createdNoticeExpiration = nil
        }
        .task(id: PatientSearchTaskID(query: viewModel.searchText, revision: searchRevision)) {
            let query = viewModel.searchText
            guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                viewModel.clearResults()
                return
            }

            do {
                try await Task.sleep(for: .milliseconds(350))
            } catch is CancellationError {
                return
            } catch {
                viewModel.reportSearchError()
                return
            }
            await viewModel.search(query)
        }
    }

    private func completePatientCreation() {
        pendingCreatedNotice = false
        createdNoticeExpiration = Date().addingTimeInterval(4)
        searchRevision += 1
    }

    private func patientRow(_ patient: Paziente) -> some View {
        VStack(alignment: .leading) {
            Text("\(patient.nome) \(patient.cognome)")
            if let citta = patient.citta, !citta.isEmpty {
                Text(citta)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct PatientSearchTaskID: Equatable {
    let query: String
    let revision: Int
}

#Preview {
    let auth = AuthenticationSession(provider: GoogleAuthService())
    NavigationStack {
        PazienteSearchView(
            service: PazienteService(
                client: APIClient(baseURL: "http://localhost:8787"),
                tokenProvider: { try await auth.getIDToken() }
            )
        )
    }
    .environmentObject(auth)
}

@MainActor
@Observable
private final class PazienteSearchViewModel {
    private let service: PazienteService

    var searchText = ""
    private(set) var patients: [Paziente] = []
    private(set) var isLoading = false
    var errorMessage: String?

    init(service: PazienteService) {
        self.service = service
    }

    func setSearchText(_ text: String) {
        searchText = String(text.prefix(100))
    }

    func clearResults() {
        patients = []
        isLoading = false
        errorMessage = nil
    }

    func search(_ query: String) async {
        isLoading = true
        errorMessage = nil
        defer {
            if searchText == query {
                isLoading = false
            }
        }

        do {
            let results = try await service.search(filter: query)
            guard !Task.isCancelled, searchText == query else { return }
            patients = results
            AppLogger.patients.info("Patient search succeeded with \(results.count) result(s)")
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            reportSearchError()
        }
    }

    func reportSearchError() {
        AppLogger.patients.error("Patient search failed")
        errorMessage = String(localized: "paziente.search.loadError")
    }
}
