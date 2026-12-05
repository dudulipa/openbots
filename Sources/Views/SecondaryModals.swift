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
                            Button {
                                store.markTopicRead(id: topic.id)
                            } label: {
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
                            .buttonStyle(.plain)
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

    private var maxDaySpend: Double {
        max(0.05, store.dailySpend.map(\.amountUSD).max() ?? 0.05)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Gasto acumulado no mês")
                                .font(.system(size: 13.5))
                                .foregroundStyle(AppTheme.textSecondary)
                            Text(store.formattedSpendBRLStyle)
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("Tokens: \(store.formattedTokenSummary)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(AppTheme.openRouterMint)
                            if store.monthlyLimitEnabled {
                                Text("Limite ativo: \(store.formattedLimitBRLStyle)")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .background(cardBg)

                        VStack(alignment: .leading, spacing: 14) {
                            Text("Distribuição semanal (US$)")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(AppTheme.textPrimary)

                            HStack(alignment: .bottom, spacing: 12) {
                                ForEach(store.dailySpend) { entry in
                                    VStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [AppTheme.openRouterMint, AppTheme.openRouterPurple],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .frame(height: max(12, CGFloat(entry.amountUSD / maxDaySpend) * 110))
                                            .opacity(entry.amountUSD > 0 ? 1.0 : 0.25)

                                        Text(entry.dayLabel)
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

                        if store.currentMonthlySpendUSD > 0 {
                            Button {
                                store.resetMonthlyUsage()
                            } label: {
                                HStack {
                                    Image(systemName: "arrow.counterclockwise")
                                    Text("Zerar estatísticas do mês")
                                        .font(.system(size: 14.5, weight: .medium))
                                }
                                .foregroundStyle(AppTheme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(cardBg)
                            }
                            .buttonStyle(.plain)
                        }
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

    @State private var isAddingMemory = false
    @State private var newTitle = ""
    @State private var newCategory = "Preferência"
    @State private var newExcerpt = ""

    private let categories = ["Preferência", "Projeto", "Finanças", "Pessoal"]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        Text("Essas memórias são enviadas automaticamente como contexto para todos os seus agentes nas conversas do OpenRouter.")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if isAddingMemory {
                            VStack(alignment: .leading, spacing: 10) {
                                TextField(
                                    "",
                                    text: $newTitle,
                                    prompt: Text("Título da memória").foregroundColor(AppTheme.textTertiary)
                                )
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(AppTheme.textPrimary)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.background))

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(categories, id: \.self) { cat in
                                            let active = newCategory == cat
                                            Button {
                                                newCategory = cat
                                            } label: {
                                                Text(cat)
                                                    .font(.system(size: 12.5, weight: .semibold))
                                                    .foregroundStyle(active ? Color(hex: 0x071A14) : AppTheme.textSecondary)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 5)
                                                    .background(Capsule().fill(active ? AppTheme.openRouterMint : AppTheme.surfaceElevated))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }

                                TextField(
                                    "",
                                    text: $newExcerpt,
                                    prompt: Text("O que os agentes devem lembrar sobre você...").foregroundColor(AppTheme.textTertiary),
                                    axis: .vertical
                                )
                                .font(.system(size: 14))
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineLimit(2...5)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.background))

                                HStack {
                                    Button("Cancelar") {
                                        isAddingMemory = false
                                        newTitle = ""
                                        newExcerpt = ""
                                    }
                                    .font(.system(size: 14))
                                    .foregroundStyle(AppTheme.textSecondary)

                                    Spacer()

                                    Button("Salvar Memória") {
                                        store.addMemory(title: newTitle, category: newCategory, excerpt: newExcerpt)
                                        isAddingMemory = false
                                        newTitle = ""
                                        newExcerpt = ""
                                    }
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color(hex: 0x071A14))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(AppTheme.openRouterMint))
                                    .disabled(newTitle.trimmingCharacters(in: .whitespaces).isEmpty || newExcerpt.trimmingCharacters(in: .whitespaces).isEmpty)
                                }
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(AppTheme.surfaceElevated)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(AppTheme.openRouterMint.opacity(0.4), lineWidth: 0.9)
                                    )
                            )
                        }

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

                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            store.deleteMemory(id: memory.id)
                                        }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(AppTheme.textTertiary)
                                            .padding(.leading, 6)
                                    }
                                    .buttonStyle(.plain)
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
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                            isAddingMemory = true
                        }
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(AppTheme.openRouterMint)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
