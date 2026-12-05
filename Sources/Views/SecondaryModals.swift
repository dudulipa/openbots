import SwiftUI

struct TopicsSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(store.topics) { topic in
                            HStack(spacing: 13) {
                                ProceduralAvatarView(spec: topic.avatar, size: 42)

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(topic.title)
                                            .font(.system(size: 15.5, weight: .semibold))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        Spacer()
                                        Text(topic.timeLabel)
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }

                                    Text("\(topic.agentName) · \(topic.preview)")
                                        .font(.system(size: 13.5))
                                        .foregroundStyle(AppTheme.textSecondary)
                                        .lineLimit(1)
                                }

                                if topic.isUnread {
                                    Circle()
                                        .fill(AppTheme.accentBlue)
                                        .frame(width: 8, height: 8)
                                }
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(AppTheme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
                                    )
                            )
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Tópicos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct UsageDetailSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let dailySpend: [(String, Double)] = [
        ("Seg", 0.32), ("Ter", 0.51), ("Qua", 0.28),
        ("Qui", 0.64), ("Sex", 0.43), ("Sáb", 0.21), ("Dom", 0.18)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Gasto acumulado (Dezembro)")
                                .font(.system(size: 13.5))
                                .foregroundStyle(AppTheme.textSecondary)
                            Text(store.formattedSpendBRLStyle)
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("Dentro do limite mensal de \(store.formattedLimitBRLStyle)")
                                .font(.system(size: 13))
                                .foregroundStyle(AppTheme.openRouterMint)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .background(cardBg)

                        VStack(alignment: .leading, spacing: 14) {
                            Text("Últimos 7 dias")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(AppTheme.textPrimary)

                            HStack(alignment: .bottom, spacing: 12) {
                                ForEach(dailySpend, id: \.0) { day, amount in
                                    VStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [AppTheme.openRouterMint, AppTheme.openRouterPurple],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .frame(height: max(18, CGFloat(amount / 0.65) * 110))

                                        Text(day)
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }
                            .frame(height: 136, alignment: .bottom)
                        }
                        .padding(18)
                        .background(cardBg)
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Uso & Custos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var cardBg: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(AppTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
            )
    }
}

struct LibraryMemoriesSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(store.memories) { memory in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(memory.category)
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(Color(hex: memory.accentHex))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 3.5)
                                        .background(Capsule().fill(Color(hex: memory.accentHex).opacity(0.16)))

                                    Spacer()

                                    Text(memory.updatedLabel)
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.textSecondary)
                                }

                                Text(memory.title)
                                    .font(.system(size: 15.5, weight: .semibold))
                                    .foregroundStyle(AppTheme.textPrimary)

                                Text(memory.excerpt)
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .lineSpacing(3)
                            }
                            .padding(15)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(AppTheme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
                                    )
                            )
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Biblioteca / Memórias")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
