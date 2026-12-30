import SwiftUI

struct AvatarView: View {
    let user: UserProfile
    var size: CGFloat = 38
    var showRing: Bool = false

    var body: some View {
        let tint = Color(hex: user.avatarColorHex)
        ZStack {
            Circle()
                .fill(tint.opacity(0.18))
            Text(user.initials)
                .font(.system(size: size * 0.40, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
        }
        .frame(width: size, height: size)
        .overlay {
            if showRing {
                Circle()
                    .strokeBorder(FSTheme.brandPrimary, lineWidth: 2.2)
            } else {
                Circle()
                    .strokeBorder(FSTheme.surfaceCard, lineWidth: 1.5)
            }
        }
    }
}

struct OverlappingAvatarsView: View {
    let users: [UserProfile]
    var size: CGFloat = 28
    var maxVisible: Int = 4

    var body: some View {
        let visible = Array(users.prefix(maxVisible))
        HStack(spacing: -(size * 0.28)) {
            ForEach(Array(visible.enumerated()), id: \.element.id) { idx, user in
                AvatarView(user: user, size: size)
                    .zIndex(Double(visible.count - idx))
            }
            if users.count > maxVisible {
                ZStack {
                    Circle().fill(FSTheme.surfacePill)
                    Text("+\(users.count - maxVisible)")
                        .font(.system(size: size * 0.34, weight: .bold))
                        .foregroundStyle(FSTheme.textMuted)
                }
                .frame(width: size, height: size)
                .overlay(Circle().strokeBorder(FSTheme.surfaceCard, lineWidth: 1.5))
            }
        }
    }
}
