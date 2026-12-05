import SwiftUI

struct ReasoningBlockView: View {
    let reasoning: ReasoningStep
    let accentColor: Color
    let toggleIdentifier: String
    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "brain")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isExpanded ? accentColor : AppTheme.textSecondary)

                    Text(reasoning.summaryLabel)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(isExpanded ? AppTheme.textPrimary.opacity(0.88) : AppTheme.textSecondary)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(.vertical, 3)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(toggleIdentifier)

            if isExpanded {
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(accentColor.opacity(0.75))
                        .frame(width: 2.5)

                    Text(reasoning.content)
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineSpacing(3.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: 300, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.surface.opacity(0.92))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(accentColor.opacity(0.22), lineWidth: 0.8)
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

struct LiveThinkingIndicatorRow: View {
    let agent: Agent
    @State private var pulse = false
    @State private var showLiveDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                    showLiveDetail.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    ZStack(alignment: .topTrailing) {
                        AgentAvatarBadge(agent: agent, size: 32)
                            .scaleEffect(pulse ? 1.04 : 0.97)

                        HStack(spacing: 2) {
                            ForEach(0..<3, id: \.self) { idx in
                                Circle()
                                    .fill(agent.avatar.color.color.adjustedBrightness(by: 0.25))
                                    .frame(width: 3, height: 3)
                                    .opacity(pulse ? 1.0 : 0.35)
                                    .animation(
                                        .easeInOut(duration: 0.85)
                                            .repeatForever(autoreverses: true)
                                            .delay(Double(idx) * 0.16),
                                        value: pulse
                                    )
                            }
                        }
                        .offset(x: 4, y: -4)
                    }

                    Text("Pensando...")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(pulse ? 0.95 : 0.65),
                                    Color.white.opacity(pulse ? 0.60 : 0.95)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.textSecondary)
                        .rotationEffect(.degrees(showLiveDetail ? 90 : 0))
                }
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chat_live_thinking_row")

            if showLiveDetail {
                Text(agent.liveThinkingPreview)
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(AppTheme.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
                    )
                    .padding(.leading, 44)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
