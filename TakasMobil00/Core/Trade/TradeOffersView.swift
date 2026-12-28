//
//  TradeOffersView.swift
//  TakasMobil00
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

class TradeOffersViewModel: ObservableObject {
    @Published var incoming: [TradeOffer] = []
    @Published var outgoing: [TradeOffer] = []
    @Published var updatingOfferId: String?
    @Published var showAlert = false
    @Published var error = ""

    private var listeners: [ListenerRegistration] = []

    func start() {
        guard listeners.isEmpty, let userId = Auth.auth().currentUser?.uid else { return }
        listeners = [
            TradeService.listenIncoming(userId: userId, onChange: { [weak self] in self?.incoming = $0 }, onError: { [weak self] in self?.show($0) }),
            TradeService.listenOutgoing(userId: userId, onChange: { [weak self] in self?.outgoing = $0 }, onError: { [weak self] in self?.show($0) })
        ]
    }

    func stop() {
        listeners.forEach { $0.remove() }
        listeners = []
    }

    func update(_ offer: TradeOffer, to status: TradeOfferStatus) {
        updatingOfferId = offer.id
        TradeService.updateStatus(offerId: offer.id, to: status, onSuccess: { [weak self] in
            self?.updatingOfferId = nil
        }, onError: { [weak self] message in
            self?.updatingOfferId = nil
            self?.show(message)
        })
    }

    private func show(_ message: String) {
        error = message
        showAlert = true
    }
}

struct TradeOffersView: View {
    @StateObject private var viewModel = TradeOffersViewModel()
    @State private var showsIncoming = true

    private var offers: [TradeOffer] {
        showsIncoming ? viewModel.incoming : viewModel.outgoing
    }

    var body: some View {
        VStack {
            Picker("Teklifler", selection: $showsIncoming) {
                Text("Gelen").tag(true)
                Text("Giden").tag(false)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            List {
                if offers.isEmpty {
                    Text("Henüz teklif yok.")
                        .foregroundStyle(.gray)
                }
                ForEach(offers) { offer in
                    TradeOfferRow(
                        offer: offer,
                        isIncoming: showsIncoming,
                        isUpdating: viewModel.updatingOfferId != nil,
                        onUpdate: { viewModel.update(offer, to: $0) }
                    )
                }
            }
        }
        .navigationTitle("Takas Teklifleri")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Hata", isPresented: $viewModel.showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(viewModel.error)
        }
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
    }
}

struct TradeOfferRow: View {
    let offer: TradeOffer
    let isIncoming: Bool
    let isUpdating: Bool
    let onUpdate: (TradeOfferStatus) -> Void

    private var statusColor: Color {
        switch offer.status {
        case .pending: return .orange
        case .accepted: return .green
        case .rejected, .cancelled: return .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(isIncoming ? offer.offered.username : offer.requested.username)
                    .font(.headline)
                Spacer()
                Text(offer.status.title)
                    .font(.footnote.bold())
                    .foregroundStyle(statusColor)
            }
            ListingRow(caption: offer.offered.caption, mediaUrl: offer.offered.mediaUrl)
            Image(systemName: "arrow.up.arrow.down")
                .foregroundStyle(.gray)
                .frame(width: 50)
            ListingRow(caption: offer.requested.caption, mediaUrl: offer.requested.mediaUrl)

            if offer.status == .pending {
                HStack {
                    if isIncoming {
                        Button("Kabul Et") { onUpdate(.accepted) }
                            .tint(.green)
                        Button("Reddet") { onUpdate(.rejected) }
                            .tint(.red)
                    } else {
                        Button("Teklifi İptal Et") { onUpdate(.cancelled) }
                            .tint(.red)
                    }
                }
                .buttonStyle(.bordered)
                .disabled(isUpdating)
            }
        }
        .padding(.vertical, 6)
    }
}
