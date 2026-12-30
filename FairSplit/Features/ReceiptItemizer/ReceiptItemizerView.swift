import SwiftUI

struct ReceiptItemizerView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    @Binding var items: [ExpenseItem]
    let onApply: (Int64) -> Void

    @State private var isScanning = true
    @State private var scanOffset: CGFloat = -24
    @State private var showAddItemSheet = false
    @State private var newItemName = ""
    @State private var newItemPrice = ""
    @State private var newItemKind: ItemKind = .item

    private var roommates: [UserProfile] {
        [
            state.user(for: state.kunjID),
            state.user(for: state.lukasID),
            state.user(for: state.annaID),
            state.user(for: state.jonasID)
        ]
    }

    private var totalCents: Int64 {
        items.reduce(0) { $0 + $1.priceCents }
    }

    private var perPersonTotals: [UUID: Int64] {
        SplitCalculator.itemizedSplit(items: items)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        // Top Scanned Receipt Banner with animated OCR laser sweep
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(FSTheme.surfacePill)
                                    .frame(width: 62, height: 82)
                                VStack(spacing: 4) {
                                    Text("REWE")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .foregroundStyle(FSTheme.textPrimary)
                                    ForEach(0..<5, id: \.self) { _ in
                                        Rectangle()
                                            .fill(FSTheme.textMuted.opacity(0.35))
                                            .frame(width: 42, height: 3)
                                    }
                                    Text(CurrencyFormatter.format(cents: totalCents))
                                        .font(.system(size: 8, weight: .bold))
                                }
                                if isScanning {
                                    Rectangle()
                                        .fill(FSTheme.brandPrimary)
                                        .frame(width: 58, height: 2.5)
                                        .shadow(color: FSTheme.brandPrimary, radius: 5)
                                        .offset(y: scanOffset)
                                }
                            }
                            .clipped()

                            VStack(alignment: .leading, spacing: 5) {
                                Text("REWE Markt Berlin • Dec 21")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(FSTheme.textPrimary)
                                Text(isScanning ? "Scanning with Apple Vision..." : "OCR Extracted • \(items.count) items")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(FSTheme.brandPrimary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(FSTheme.brandSoft))
                                Text(CurrencyFormatter.format(cents: totalCents))
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(FSTheme.textPrimary)
                            }
                            Spacer()
                        }
                        .fsCard(padding: 14)

                        Text("Tap roommate initials to assign each item")
                            .font(.system(size: 13))
                            .foregroundStyle(FSTheme.textMuted)
                            .padding(.horizontal, 4)

                        // Itemized List Card
                        VStack(spacing: 0) {
                            ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Text(item.name)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(FSTheme.textPrimary)
                                        Spacer()
                                        Text(CurrencyFormatter.format(cents: item.priceCents))
                                            .font(.system(size: 15, weight: .bold))
                                            .monospacedDigit()
                                            .foregroundStyle(FSTheme.textPrimary)
                                    }

                                    HStack(spacing: 10) {
                                        ForEach(roommates) { rm in
                                            let selected = item.assignedUserIds.contains(rm.id)
                                            let color = Color(hex: rm.avatarColorHex)
                                            Button {
                                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                                withAnimation(MotionTokens.bouncy) {
                                                    if selected && items[idx].assignedUserIds.count > 1 {
                                                        items[idx].assignedUserIds.remove(rm.id)
                                                    } else {
                                                        items[idx].assignedUserIds.insert(rm.id)
                                                    }
                                                }
                                            } label: {
                                                Text(String(rm.shortName.prefix(1)))
                                                    .font(.system(size: 12.5, weight: .bold))
                                                    .foregroundStyle(selected ? .white : FSTheme.textMuted)
                                                    .frame(width: 28, height: 28)
                                                    .background(Circle().fill(selected ? color : FSTheme.surfacePill))
                                                    .scaleEffect(selected ? 1.05 : 0.96)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        Spacer()
                                        Text("\(item.assignedUserIds.count) split")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(FSTheme.textMuted)
                                    }
                                }
                                .padding(14)
                                .fsStaggerAppear(index: idx)

                                if idx < items.count - 1 {
                                    Divider().padding(.leading, 14)
                                }
                            }
                        }
                        .background(RoundedRectangle(cornerRadius: FSTheme.cardRadius).fill(FSTheme.surfaceCard))
                        .overlay(RoundedRectangle(cornerRadius: FSTheme.cardRadius).strokeBorder(FSTheme.borderSubtle))

                        // Action Chips
                        HStack(spacing: 10) {
                            Button {
                                newItemKind = .item
                                showAddItemSheet = true
                            } label: {
                                Label("Add Item Manually", systemImage: "plus")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(FSTheme.textPrimary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(Capsule().fill(FSTheme.surfaceCard))
                                    .overlay(Capsule().strokeBorder(FSTheme.borderSubtle))
                            }
                            Button {
                                newItemKind = .tax
                                showAddItemSheet = true
                            } label: {
                                Label("Tax / Tip / Discount", systemImage: "plus")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(FSTheme.textPrimary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(Capsule().fill(FSTheme.surfaceCard))
                                    .overlay(Capsule().strokeBorder(FSTheme.borderSubtle))
                            }
                        }
                    }
                    .padding(16)
                }

                // Sticky Bottom Summary Card
                VStack(spacing: 12) {
                    HStack {
                        Text("Receipt Total: \(CurrencyFormatter.format(cents: totalCents))")
                            .font(.system(size: 15, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(FSTheme.textPrimary)
                        Spacer()
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(roommates) { rm in
                                let amt = perPersonTotals[rm.id] ?? 0
                                let color = Color(hex: rm.avatarColorHex)
                                Text("\(rm.shortName): \(CurrencyFormatter.format(cents: amt))")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(color)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(color.opacity(0.12)))
                                    .overlay(Capsule().strokeBorder(color.opacity(0.45), lineWidth: 1))
                                    .contentTransition(.numericText(value: Double(amt)))
                            }
                        }
                    }

                    Button {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        onApply(totalCents)
                        dismiss()
                    } label: {
                        Text("Save \(CurrencyFormatter.format(cents: totalCents)) Split")
                    }
                    .buttonStyle(FSPrimaryButtonStyle())
                }
                .padding(16)
                .background(
                    FSTheme.surfaceCard
                        .shadow(color: .black.opacity(0.08), radius: 14, x: 0, y: -4)
                        .ignoresSafeArea(edges: .bottom)
                )
            }
            .background(FSTheme.background.ignoresSafeArea())
            .navigationTitle("Itemize Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        onApply(totalCents)
                        dismiss()
                    }
                    .foregroundStyle(FSTheme.brandPrimary)
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 0.75).repeatCount(2, autoreverses: true)) {
                    scanOffset = 24
                }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(1200))
                    withAnimation(MotionTokens.smooth) { isScanning = false }
                }
            }
            .sheet(isPresented: $showAddItemSheet) {
                NavigationStack {
                    Form {
                        TextField(newItemKind == .item ? "Item name (e.g. Apples)" : "Tax / Tip / Discount", text: $newItemName)
                        TextField("Amount (€) e.g. 3.50", text: $newItemPrice)
                            .keyboardType(.decimalPad)
                    }
                    .navigationTitle(newItemKind == .item ? "Add Item" : "Add Adjustment")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAddItemSheet = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Add") {
                                if let cents = CurrencyFormatter.parseCents(from: newItemPrice), cents > 0 {
                                    items.append(ExpenseItem(
                                        id: UUID(),
                                        name: newItemName.isEmpty ? "Extra Item" : newItemName,
                                        priceCents: cents,
                                        kind: newItemKind,
                                        assignedUserIds: Set(roommates.map(\.id))
                                    ))
                                }
                                newItemName = ""
                                newItemPrice = ""
                                showAddItemSheet = false
                            }
                        }
                    }
                }
                .presentationDetents([.height(260)])
            }
        }
    }
}
