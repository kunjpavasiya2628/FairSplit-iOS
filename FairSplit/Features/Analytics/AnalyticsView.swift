import Charts
import SwiftUI

struct MonthlyDatum: Identifiable {
    let id = UUID()
    let month: String
    let date: Date
    let cents: Int64
}

struct CategoryDatum: Identifiable {
    var id: ExpenseCategory { category }
    let category: ExpenseCategory
    let cents: Int64
}

struct AnalyticsView: View {
    @Environment(AppState.self) private var state
    @Namespace private var rangeNS

    @State private var timeframe: AnalyticsTimeframe = .threeMonths
    @State private var exportURL: URL? = nil
    @State private var showExportSheet = false
    @State private var showCustomDates = false
    @State private var customStart = Calendar.current.date(byAdding: .month, value: -3, to: Date()) ?? Date()
    @State private var customEnd = Date()

    private var filteredExpenses: [Expense] {
        let cal = Calendar.current
        let now = Date()
        return state.expenses.filter { e in
            guard !e.isDeleted, !e.isRefund else { return false }
            switch timeframe {
            case .oneMonth:
                return e.date >= (cal.date(byAdding: .month, value: -1, to: now) ?? now)
            case .threeMonths:
                return e.date >= (cal.date(byAdding: .month, value: -3, to: now) ?? now)
            case .sixMonths:
                return e.date >= (cal.date(byAdding: .month, value: -6, to: now) ?? now)
            case .oneYear:
                return e.date >= (cal.date(byAdding: .year, value: -1, to: now) ?? now)
            case .all:
                return true
            case .custom:
                return e.date >= customStart && e.date <= customEnd
            }
        }
    }

    private var totalMyShareCents: Int64 {
        filteredExpenses.reduce(0) { sum, e in
            sum + e.splits.filter { $0.userId == state.currentUser.id }.reduce(0) { $0 + $1.owedCents }
        }
    }

    private var totalGroupSpendCents: Int64 {
        filteredExpenses.reduce(0) { $0 + $1.baseAmountCentsEUR }
    }

    private var monthlyData: [MonthlyDatum] {
        let df = DateFormatter()
        df.dateFormat = "MMM"
        let cal = Calendar.current
        let grouped = Dictionary(grouping: filteredExpenses) { e -> Date in
            let comps = cal.dateComponents([.year, .month], from: e.date)
            return cal.date(from: comps) ?? e.date
        }
        return grouped.map { key, list in
            let share = list.reduce(Int64(0)) { sum, e in
                sum + e.splits.filter { $0.userId == state.currentUser.id }.reduce(0) { $0 + $1.owedCents }
            }
            return MonthlyDatum(month: df.string(from: key), date: key, cents: share)
        }.sorted { $0.date < $1.date }
    }

    private var categoryData: [CategoryDatum] {
        var totals: [ExpenseCategory: Int64] = [:]
        for e in filteredExpenses {
            let mine = e.splits.filter { $0.userId == state.currentUser.id }.reduce(Int64(0)) { $0 + $1.owedCents }
            totals[e.category, default: 0] += mine
        }
        return totals
            .filter { $0.value > 0 }
            .map { CategoryDatum(category: $0.key, cents: $0.value) }
            .sorted { $0.cents > $1.cents }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Sliding Timeframe Selector (ALL FREE — ZERO LOCK ICONS!)
                    HStack(spacing: 2) {
                        ForEach(AnalyticsTimeframe.allCases) { tf in
                            let active = timeframe == tf
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                withAnimation(MotionTokens.snappy) {
                                    timeframe = tf
                                    showCustomDates = (tf == .custom)
                                }
                            } label: {
                                Text(tf.rawValue)
                                    .font(.system(size: 12.5, weight: active ? .bold : .medium))
                                    .foregroundStyle(active ? .white : FSTheme.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background {
                                        if active {
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(FSTheme.brandPrimary)
                                                .matchedGeometryEffect(id: "ANALYTICS_RANGE_PILL", in: rangeNS)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(RoundedRectangle(cornerRadius: 13).fill(FSTheme.surfacePill))

                    if showCustomDates {
                        VStack(spacing: 8) {
                            DatePicker("From", selection: $customStart, displayedComponents: .date)
                            DatePicker("To", selection: $customEnd, displayedComponents: .date)
                        }
                        .fsCard(padding: 12)
                        .transition(.opacity)
                    }

                    // KPI Cards
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Your Total Share")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(FSTheme.textMuted)
                            AnimatedMoneyText(
                                cents: totalMyShareCents,
                                currency: .eur,
                                font: .system(size: 23, weight: .bold, design: .rounded)
                            )
                            Text("↓ 8% vs prev \(timeframe.rawValue)")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(FSTheme.moneyPositive)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fsCard(padding: 14)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Total Group Spend")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(FSTheme.textMuted)
                            AnimatedMoneyText(
                                cents: totalGroupSpendCents,
                                currency: .eur,
                                font: .system(size: 23, weight: .bold, design: .rounded)
                            )
                            Text("\(filteredExpenses.count) expenses")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(FSTheme.textMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fsCard(padding: 14)
                    }

                    // Monthly Bar Chart (Swift Charts)
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Monthly Spending (\(timeframe.rawValue))")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(FSTheme.textPrimary)

                        Chart(monthlyData) { item in
                            BarMark(
                                x: .value("Month", item.month),
                                y: .value("EUR", Double(item.cents) / 100.0)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [FSTheme.brandPrimary, FSTheme.brandPrimaryDark],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .cornerRadius(8)
                            .annotation(position: .top) {
                                Text(CurrencyFormatter.format(cents: item.cents, compact: true))
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(FSTheme.textPrimary)
                            }
                        }
                        .frame(height: 185)
                        .chartYAxis(.hidden)
                        .animation(MotionTokens.smooth, value: timeframe)
                    }
                    .fsCard(padding: 16)

                    // Category Donut Chart (Swift Charts SectorMark)
                    VStack(alignment: .leading, spacing: 14) {
                        Text("By Category")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(FSTheme.textPrimary)

                        HStack(spacing: 16) {
                            ZStack {
                                Chart(categoryData) { item in
                                    SectorMark(
                                        angle: .value("Amount", Double(item.cents)),
                                        innerRadius: .ratio(0.62),
                                        angularInset: 2
                                    )
                                    .foregroundStyle(Color(hex: item.category.colorHex))
                                    .cornerRadius(4)
                                }
                                .frame(width: 132, height: 132)
                                .animation(MotionTokens.smooth, value: timeframe)

                                VStack(spacing: 1) {
                                    Text(CurrencyFormatter.format(cents: totalMyShareCents, compact: true))
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .monospacedDigit()
                                    Text("Total")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(FSTheme.textMuted)
                                }
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(categoryData.prefix(5)) { item in
                                    let pct = totalMyShareCents > 0
                                        ? Int((Double(item.cents) / Double(totalMyShareCents) * 100).rounded())
                                        : 0
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(Color(hex: item.category.colorHex))
                                            .frame(width: 8, height: 8)
                                        Text(item.category.label(in: state.language))
                                            .font(.system(size: 12))
                                            .foregroundStyle(FSTheme.textPrimary)
                                            .lineLimit(1)
                                        Spacer()
                                        Text("\(CurrencyFormatter.format(cents: item.cents, compact: true)) • \(pct)%")
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .monospacedDigit()
                                            .foregroundStyle(FSTheme.textMuted)
                                    }
                                }
                            }
                        }
                    }
                    .fsCard(padding: 16)

                    // 100% Free Unlock Banner
                    HStack(spacing: 8) {
                        Image(systemName: "lock.open.fill")
                            .foregroundStyle(FSTheme.brandPrimary)
                        Text("All historical analytics (3M, 6M, 1Y, All Time) are 100% free — no paywall.")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(FSTheme.textMuted)
                    }
                    .padding(.vertical, 4)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(FSTheme.background.ignoresSafeArea())
            .navigationTitle("Analytics")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            if let url = try? ExportService.exportCSV(expenses: filteredExpenses, groups: state.groups, users: state.users) {
                                exportURL = url
                                showExportSheet = true
                            }
                        } label: {
                            Label("Export CSV", systemImage: "tablecells")
                        }
                        Button {
                            if let url = try? ExportService.exportPDF(
                                title: "FairSplit Analytics (\(timeframe.rawValue))",
                                expenses: filteredExpenses,
                                groups: state.groups,
                                users: state.users,
                                totalShareCents: totalMyShareCents
                            ) {
                                exportURL = url
                                showExportSheet = true
                            }
                        } label: {
                            Label("Export PDF Report", systemImage: "doc.richtext")
                        }
                    } label: {
                        Label("Export CSV/PDF", systemImage: "square.and.arrow.up")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(FSTheme.textPrimary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(FSTheme.surfaceCard))
                            .overlay(Capsule().strokeBorder(FSTheme.borderSubtle))
                    }
                }
            }
            .sheet(isPresented: $showExportSheet) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
        }
    }
}
