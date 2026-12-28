//
//  StoreKitManager.swift
//  This is the End
//

import Foundation
import StoreKit

/// Outcome of a StoreKit 2 purchase attempt surfaced to ``StoreViewController``.
enum StorePurchaseResult: Equatable {
    case purchased(message: String)
    case pending
    case cancelled
    case unavailable(message: String)
    case failed(message: String)
}

/// StoreKit 2 manager handling product catalog fetches, verified purchases, transaction updates,
/// and non-consumable badge restoration into ``StoreWallet``.
@MainActor
final class StoreKitManager {
    static let shared = StoreKitManager()

    private(set) var productsByID: [String: Product] = [:]
    private var transactionListener: Task<Void, Never>?

    private init() {
        transactionListener = listenForTransactionUpdates()
    }

    deinit {
        transactionListener?.cancel()
    }

    /// Fetches all registered ``StoreCatalog`` products from StoreKit 2.
    func loadProducts() async {
        do {
            let fetched = try await Product.products(for: StoreCatalog.allProductIDs)
            var map: [String: Product] = [:]
            for product in fetched {
                map[product.id] = product
            }
            productsByID = map
        } catch {
            // Gracefully keep fallback display prices when offline or running without StoreKit config.
            productsByID = [:]
        }
    }

    /// Returns the localized StoreKit 2 display price if loaded, or `fallback` otherwise.
    func displayPrice(for productID: String, fallback: String) -> String {
        productsByID[productID]?.displayPrice ?? fallback
    }

    /// Initiates a StoreKit 2 purchase for `productID`, verifies the signed transaction,
    /// fulfills it into ``StoreWallet``, and finishes the transaction.
    func purchase(productID: String, wallet: StoreWallet = .shared) async -> StorePurchaseResult {
        if productsByID[productID] == nil {
            await loadProducts()
        }
        guard let product = productsByID[productID] else {
            return .unavailable(message: "STOREKIT PRODUCT UNAVAILABLE IN SANDBOX")
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try verify(verification)
                let msg = wallet.fulfillProduct(id: transaction.productID) ?? "PURCHASE COMPLETE!"
                await transaction.finish()
                return .purchased(message: msg)
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .failed(message: "UNKNOWN PURCHASE STATE")
            }
        } catch {
            return .failed(message: error.localizedDescription.uppercased())
        }
    }

    /// Syncs with the App Store and restores all verified non-consumable badge entitlements.
    func restorePurchases(wallet: StoreWallet = .shared) async -> Int {
        try? await AppStore.sync()
        var restoredCount = 0
        for await verification in Transaction.currentEntitlements {
            if let transaction = try? verify(verification) {
                if let badge = StoreCatalog.badges.first(where: { $0.productID == transaction.productID }),
                   !wallet.ownsBadge(badge.type) {
                    wallet.unlockBadge(badge.type)
                    restoredCount += 1
                }
            }
        }
        return restoredCount
    }

    /// Listens for out-of-band transactions (Ask to Buy approvals, interrupted purchases, renewals).
    private func listenForTransactionUpdates() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await verification in Transaction.updates {
                guard let self else { break }
                if let transaction = try? self.verifyNonisolated(verification) {
                    await MainActor.run {
                        _ = StoreWallet.shared.fulfillProduct(id: transaction.productID)
                    }
                    await transaction.finish()
                }
            }
        }
    }

    private func verify<T>(_ verification: VerificationResult<T>) throws -> T {
        switch verification {
        case .verified(let safe):
            return safe
        case .unverified(_, let error):
            throw error
        }
    }

    nonisolated private func verifyNonisolated<T>(_ verification: VerificationResult<T>) throws -> T {
        switch verification {
        case .verified(let safe):
            return safe
        case .unverified(_, let error):
            throw error
        }
    }
}
