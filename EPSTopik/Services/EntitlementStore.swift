import Foundation
import Observation
import StoreKit

/// Premium obuna holati (StoreKit 2). Server shart emas: Apple tranzaksiyalarni qurilmada tekshiradi.
@MainActor
@Observable
final class EntitlementStore {
    enum ProductID {
        static let monthly = "uz.epstopik.app.premium.monthly"
        static let quarterly = "uz.epstopik.app.premium.quarterly"
        static let yearly = "uz.epstopik.app.premium.yearly"
        static let all = [monthly, quarterly, yearly]
        /// Paywall'da oldindan tanlangan reja: 3 oylik "Imtihongacha".
        static let recommended = quarterly
    }

    private(set) var products: [Product] = []
    private(set) var hasActiveSubscription = false
    private(set) var isLoadingProducts = false
    private(set) var isPurchasing = false
    var errorMessage: String?

    #if DEBUG
    /// Faqat Debug build'da: Premium'ni sinash uchun qo'lda yoqish.
    var debugPremium: Bool {
        get { storedDebugPremium }
        set {
            storedDebugPremium = newValue
            UserDefaults.standard.set(newValue, forKey: SettingsKey.debugPremium)
        }
    }
    private var storedDebugPremium = UserDefaults.standard.bool(forKey: SettingsKey.debugPremium)
    #endif

    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
                await self?.refreshEntitlements()
            }
        }
    }

    var isPremium: Bool {
        #if DEBUG
        return hasActiveSubscription || debugPremium
        #else
        return hasActiveSubscription
        #endif
    }

    func start() async {
        await refreshEntitlements()
        if products.isEmpty { await loadProducts() }
    }

    func loadProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            let loaded = try await Product.products(for: ProductID.all)
            products = loaded.sorted { $0.price < $1.price }
            errorMessage = nil
        } catch {
            errorMessage = "Narxlarni yuklab bo'lmadi. Internetni tekshirib, qayta urinib ko'ring."
        }
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if ProductID.all.contains(transaction.productID), transaction.revocationDate == nil {
                active = true
            }
        }
        hasActiveSubscription = active
    }

    /// - Returns: xarid muvaffaqiyatli bo'lsa `true`.
    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    errorMessage = "Xaridni tasdiqlab bo'lmadi."
                    return false
                }
                await transaction.finish()
                await refreshEntitlements()
                return true
            case .pending:
                errorMessage = "Xarid tasdiqlanishi kutilmoqda (masalan, oila a'zosi ruxsati)."
                return false
            case .userCancelled:
                return false
            @unknown default:
                return false
            }
        } catch {
            errorMessage = "Xarid amalga oshmadi: \(error.localizedDescription)"
            return false
        }
    }

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !hasActiveSubscription {
                errorMessage = "Faol obuna topilmadi."
            }
        } catch {
            errorMessage = "Xaridlarni tiklab bo'lmadi: \(error.localizedDescription)"
        }
    }
}

extension Product {
    /// "1 oy", "3 oy", "1 yil".
    var periodText: String {
        guard let period = subscription?.subscriptionPeriod else { return "" }
        let unit: String
        switch period.unit {
        case .day: unit = "kun"
        case .week: unit = "hafta"
        case .month: unit = "oy"
        case .year: unit = "yil"
        @unknown default: unit = ""
        }
        return "\(period.value) \(unit)"
    }

    /// Bepul sinov muddati bo'lsa, masalan "7 kun bepul".
    var freeTrialText: String? {
        guard let offer = subscription?.introductoryOffer, offer.paymentMode == .freeTrial else { return nil }
        let period = offer.period
        let days: Int
        switch period.unit {
        case .day: days = period.value
        case .week: days = period.value * 7
        case .month: days = period.value * 30
        case .year: days = period.value * 365
        @unknown default: days = period.value
        }
        return "\(days) kun bepul"
    }
}

enum AppLinks {
    /// Apple'ning standart foydalanish shartlari (EULA).
    static let termsOfUse = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    /// TODO: App Store'ga yuborishdan oldin haqiqiy maxfiylik siyosati sahifasini qo'ying.
    static let privacyPolicy = URL(string: "https://github.com/diyorbekabdulaxatov/eps-topik/blob/main/PRIVACY.md")!
}
