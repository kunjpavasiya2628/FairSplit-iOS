import SwiftUI

struct RootTabView: View {
    @Environment(AppState.self) private var state
    @Namespace private var tabNamespace
    @State private var fabRotated = false

    var body: some View {
        @Bindable var state = state

        ZStack(alignment: .bottom) {
            Group {
                switch state.selectedTab {
                case .groups:
                    GroupsDashboardView()
                case .friends:
                    FriendsView()
                case .activity:
                    ActivityView()
                case .charts:
                    AnalyticsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 76)
            }

            customTabBar
        }
        .background(FSTheme.background.ignoresSafeArea())
        .sheet(isPresented: $state.showAddExpenseSheet, onDismiss: {
            withAnimation(MotionTokens.snappy) { fabRotated = false }
            state.preselectedGroupForNewExpense = nil
        }) {
            AddExpenseView(preselectedGroupId: state.preselectedGroupForNewExpense)
                .environment(state)
        }
        .sheet(isPresented: $state.showAccountSheet) {
            AccountView()
                .environment(state)
        }
        .overlay(ConfettiOverlay(isShowing: $state.showConfetti))
        .overlay(alignment: .top) {
            if let toast = state.toastMessage {
                toastBanner(toast)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(99)
                    .padding(.top, 8)
            }
        }
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabButton(.groups)
            tabButton(.friends)

            // Raised Center '+' FAB
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                withAnimation(MotionTokens.bouncy) {
                    fabRotated = true
                    state.preselectedGroupForNewExpense = nil
                    state.showAddExpenseSheet = true
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [FSTheme.brandPrimary, FSTheme.brandPrimaryDark],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 54, height: 54)
                        .shadow(color: FSTheme.brandPrimary.opacity(0.38), radius: 10, x: 0, y: 5)
                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(fabRotated ? 45 : 0))
                }
            }
            .buttonStyle(FSPressScaleStyle())
            .offset(y: -14)
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Add Expense")

            tabButton(.activity)
            tabButton(.charts)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(alignment: .top) {
                    Divider().opacity(0.6)
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let isSelected = state.selectedTab == tab
        return Button {
            if state.selectedTab != tab {
                UISelectionFeedbackGenerator().selectionChanged()
                withAnimation(MotionTokens.snappy) {
                    state.selectedTab = tab
                }
            }
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if isSelected {
                        Capsule()
                            .fill(FSTheme.brandSoft)
                            .frame(width: 44, height: 28)
                            .matchedGeometryEffect(id: "ACTIVE_TAB_PILL", in: tabNamespace)
                    }
                    Image(systemName: tab.icon)
                        .font(.system(size: 18, weight: isSelected ? .bold : .medium))
                        .symbolEffect(.bounce, value: isSelected)
                        .foregroundStyle(isSelected ? FSTheme.brandPrimary : FSTheme.textMuted)
                }
                .frame(height: 28)

                Text(tab.title)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? FSTheme.brandPrimary : FSTheme.textMuted)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func toastBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(FSTheme.brandPrimary)
            Text(message)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(FSTheme.textPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(FSTheme.surfaceCard)
                .shadow(color: .black.opacity(0.12), radius: 14, x: 0, y: 6)
        )
        .overlay(Capsule().strokeBorder(FSTheme.brandPrimary.opacity(0.35), lineWidth: 1))
    }
}
