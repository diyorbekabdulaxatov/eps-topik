import StoreKit
import SwiftUI

/// Premium obuna sahifasi. Faqat Apple In-App Purchase (iOS ichida boshqa to'lov usuliga yo'naltirilmaydi).
struct PaywallView: View {
    /// Nima uchun ochildi (masalan, "Bugungi 20 ta bepul savol tugadi").
    var reason: String?

    @Environment(EntitlementStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var selectedId = EntitlementStore.ProductID.recommended

    private let benefits: [(String, String)] = [
        ("character.book.closed.fill", "Barcha lug'at mavzulari va yangi qo'shiladigan so'zlar"),
        ("infinity", "Cheksiz mashq: kunlik 20 savol chegarasi yo'q"),
        ("timer", "Cheksiz mock imtihon va natijalar tahlili"),
        ("bookmark.fill", "To'liq xatolar daftari va aqlli takrorlash"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(benefits, id: \.1) { icon, text in
                            Label {
                                Text(text).font(.body)
                            } icon: {
                                Image(systemName: icon).foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    plans
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) { purchaseBar }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Yopish") { dismiss() }
                }
            }
            .task { if store.products.isEmpty { await store.loadProducts() } }
            .onChange(of: store.isPremium) { _, isPremium in
                if isPremium { dismiss() }
            }
            .alert("Xabar", isPresented: errorBinding) {
                Button("OK", role: .cancel) { store.errorMessage = nil }
            } message: {
                Text(store.errorMessage ?? "")
            }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "crown.fill")
                .font(.system(size: 52))
                .foregroundStyle(.yellow.gradient)
            Text("Premium")
                .font(.largeTitle.bold())
            Text(reason ?? "Imtihonga to'liq tayyorlaning")
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var plans: some View {
        if store.products.isEmpty {
            VStack(spacing: 12) {
                if store.isLoadingProducts {
                    ProgressView()
                } else {
                    Text("Narxlar hozircha mavjud emas.")
                        .foregroundStyle(.secondary)
                    Button("Qayta urinish") { Task { await store.loadProducts() } }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 120)
        } else {
            VStack(spacing: 12) {
                ForEach(store.products, id: \.id) { product in
                    PlanRow(
                        product: product,
                        isSelected: product.id == selectedId,
                        isRecommended: product.id == EntitlementStore.ProductID.recommended
                    )
                    .onTapGesture { selectedId = product.id }
                }
            }
        }
    }

    private var selectedProduct: Product? {
        store.products.first { $0.id == selectedId } ?? store.products.first
    }

    private var purchaseBar: some View {
        VStack(spacing: 10) {
            Button {
                guard let product = selectedProduct else { return }
                Task { await store.purchase(product) }
            } label: {
                if store.isPurchasing {
                    ProgressView().tint(.white)
                } else {
                    Text(selectedProduct?.freeTrialText.map { "\($0) — boshlash" } ?? "Davom etish")
                }
            }
            .buttonStyle(.primary)
            .disabled(selectedProduct == nil || store.isPurchasing)

            if let product = selectedProduct {
                Text(renewalNote(product))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 16) {
                Button("Xaridlarni tiklash") { Task { await store.restorePurchases() } }
                Button("Shartlar") { openURL(AppLinks.termsOfUse) }
                Button("Maxfiylik") { openURL(AppLinks.privacyPolicy) }
            }
            .font(.footnote)
            .buttonStyle(.borderless)
        }
        .padding()
        .background(.bar)
    }

    private func renewalNote(_ product: Product) -> String {
        let trial = product.freeTrialText.map { "\($0), keyin " } ?? ""
        return "\(trial)\(product.displayPrice) / \(product.periodText). Obuna avtomatik yangilanadi; App Store sozlamalarida istalgan vaqtda bekor qilish mumkin."
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })
    }
}

private struct PlanRow: View {
    let product: Product
    let isSelected: Bool
    let isRecommended: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(product.periodText.capitalized).font(.headline)
                    if isRecommended {
                        Text("Imtihongacha")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .foregroundStyle(.white)
                            .background(Color.orange, in: Capsule())
                    }
                }
                if let trial = product.freeTrialText {
                    Text(trial).font(.subheadline).foregroundStyle(Theme.correct)
                }
            }
            Spacer()
            Text(product.displayPrice)
                .font(.headline.monospacedDigit())
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
