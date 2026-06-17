import SwiftUI

struct SubscriptionGateSheet: View {
    let onDismiss: () -> Void
    let onGoToSubscription: () -> Void

    @State private var dragOffset: CGFloat = 0

    private var sheetShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 40,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 40,
            style: .continuous
        )
    }

    var body: some View {
        panel
            .compositingGroup()
            .offset(y: dragOffset)
    }

    private var dismissDragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = max(0, value.translation.height)
            }
            .onEnded { value in
                if value.translation.height > 100 || value.predictedEndTranslation.height > 180 {
                    onDismiss()
                }
                withAnimation(.easeOut(duration: 0.2)) {
                    dragOffset = 0
                }
            }
    }

    private var panel: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Capsule()
                    .fill(NeonTheme.surfaceContainerHighest)
                    .frame(width: 48, height: 4)
                    .padding(.top, 12)
                    .padding(.bottom, 20)

                Image(systemName: "lock.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(NeonTheme.primary)
                    .padding(.bottom, 16)

                Text(L10n.subscriptionExpiredTitle)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(NeonTheme.onSurface)
                    .padding(.bottom, 12)

                Text(L10n.subscriptionExpiredMessage)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(NeonTheme.onSurfaceVariant)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 24)
            }
            .contentShape(Rectangle())
            .gesture(dismissDragGesture)

            actionButtons
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity)
        .background {
            sheetShape
                .fill(NeonTheme.surfaceContainer)
        }
        .overlay {
            sheetShape
                .strokeBorder(
                    LinearGradient(
                        colors: [NeonTheme.secondary.opacity(0.45), NeonTheme.secondary.opacity(0.12)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
        }
        .clipShape(sheetShape)
        .safeAreaPadding(.bottom, 12)
        .shadow(color: NeonTheme.secondary.opacity(0.12), radius: 20, y: -6)
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button(action: onDismiss) {
                ZStack {
                    Rectangle()
                        .fill(NeonTheme.surfaceContainer)
                    Rectangle()
                        .strokeBorder(NeonTheme.outline.opacity(0.35), lineWidth: 1)
                    Text(L10n.close.uppercased())
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(NeonTheme.onSurfaceVariant)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 48)
            }
            .buttonStyle(.plain)

            Button(action: onGoToSubscription) {
                ZStack {
                    Rectangle()
                        .fill(NeonTheme.primary)
                    Text(L10n.goToSubscription.uppercased())
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(NeonTheme.background)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 48)
            }
            .buttonStyle(.plain)
        }
        .compositingGroup()
        .padding(.bottom, 16)
    }
}
