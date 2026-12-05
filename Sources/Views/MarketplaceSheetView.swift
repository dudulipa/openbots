import SwiftUI

struct MarketplaceSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var searchQuery = ""
    @State private var selectedKind: FilterKind = .all
    @State private var selectedItem: MarketplaceItem?

    enum FilterKind: String, CaseIterable, Identifiable {
        case all = "Todos"
        case agents = "Agentes"
        case skills = "Skills"
        var id: String { rawValue }
    }

    private var filteredItems: [MarketplaceItem] {
        MarketplaceCatalog.items.filter { item in
            let matchesKind: Bool
            switch selectedKind {
            case .all: matchesKind = true
            case .agents: matchesKind = item.kind == .agent
            case .skills: matchesKind = item.kind == .skill
            }
            guard matchesKind else { return false }

            let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !q.isEmpty else { return true }
            return item.name.localizedCaseInsensitiveContains(q)
                || item.tagline.localizedCaseInsensitiveContains(q)
                || item.category.rawValue.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        // Filter chips
                        HStack(spacing: 8) {
                            ForEach(FilterKind.allCases) { kind in
                                let active = selectedKind == kind
                                Button {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        selectedKind = kind
                                    }
                                } label: {
                                    Text(kind.rawValue)
                                        .font(.system(size: 13.5, weight: active ? .semibold : .medium))
                                        .foregroundStyle(active ? Color(hex: 0x071A14) : AppTheme.textSecondary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(Capsule().fill(active ? AppTheme.openRouterMint : AppTheme.surface))
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                        }

                        // Search bar
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(AppTheme.textSecondary)
                            TextField(
                                "",
                                text: $searchQuery,
                                prompt: Text("Buscar skills e agentes prontos...").foregroundColor(AppTheme.textSecondary)
                            )
                            .font(.system(size: 15))
                            .foregroundStyle(AppTheme.textPrimary)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 44)
                        .background(
                            Capsule()
                                .fill(AppTheme.surface)
                                .overlay(Capsule().stroke(AppTheme.subtleBorder, lineWidth: 0.8))
                        )

                        // Listings
                        LazyVStack(spacing: 12) {
                            ForEach(filteredItems) { item in
                                Button {
                                    selectedItem = item
                                } label: {
                                    listingRow(item)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Loja OpenBot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
            .sheet(item: $selectedItem) { item in
                MarketplaceDetailSheet(item: item) {
                    dismiss()
                }
                .environmentObject(store)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func listingRow(_ item: MarketplaceItem) -> some View {
        let accent = Color(hex: item.accentHex)
        let isAgentInstalled = item.kind == .agent && store.agents.contains(where: { $0.id == "mkt-\(item.slug)" })

        return HStack(spacing: 14) {
            if let spec = item.avatarPreview {
                ProceduralAvatarView(spec: spec, size: 48)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [accent.opacity(0.32), accent.opacity(0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                    Image(systemName: item.iconSymbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(accent)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(item.kind.rawValue)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(accent.opacity(0.16)))
                }

                Text(item.tagline)
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)
            }

            Spacer()

            if isAgentInstalled {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(AppTheme.openRouterMint)
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.textTertiary)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                .fill(AppTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                        .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
                )
        )
    }
}

private struct MarketplaceDetailSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let item: MarketplaceItem
    let onOpenChatAndCloseParent: () -> Void

    private var accent: Color { Color(hex: item.accentHex) }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // Gradient Hero Card (ported from OpenBot ListingGradient)
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 14) {
                                if let spec = item.avatarPreview {
                                    ProceduralAvatarView(spec: spec, size: 64)
                                } else {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(accent.opacity(0.24))
                                            .frame(width: 60, height: 60)
                                        Image(systemName: item.iconSymbol)
                                            .font(.system(size: 26, weight: .semibold))
                                            .foregroundStyle(accent)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.name)
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text("\(item.kind.rawValue) · \(item.category.rawValue) · \(item.creator)")
                                        .font(.system(size: 13))
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                            }

                            Text(item.tagline)
                                .font(.system(size: 15))
                                .foregroundStyle(AppTheme.textPrimary.opacity(0.92))

                            // Example Request (Try in chat)
                            Button {
                                if item.kind == .agent {
                                    let installed = store.installMarketplaceAgent(item)
                                    store.tryPromptInChat(agentId: installed.id, prompt: item.examplePrompt)
                                } else {
                                    let targetId = store.visibleAgents.first(where: { $0.installedSkillSlugs.contains(item.slug) })?.id
                                        ?? store.visibleAgents.first?.id ?? "guru"
                                    if let target = store.agent(for: targetId), !target.installedSkillSlugs.contains(item.slug) {
                                        store.toggleSkill(item.slug, on: targetId)
                                    }
                                    store.tryPromptInChat(agentId: targetId, prompt: item.examplePrompt)
                                }
                                dismiss()
                                onOpenChatAndCloseParent()
                            } label: {
                                HStack {
                                    Text(item.examplePrompt)
                                        .font(.system(size: 13.5))
                                        .foregroundStyle(AppTheme.textPrimary)
                                        .multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName: "arrow.up.circle.fill")
                                        .font(.system(size: 24))
                                        .foregroundStyle(accent)
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color.black.opacity(0.32))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [accent.opacity(0.28), AppTheme.surface],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .stroke(accent.opacity(0.35), lineWidth: 1)
                                )
                        )

                        if item.kind == .agent {
                            Button {
                                let installed = store.installMarketplaceAgent(item)
                                store.pendingOpenAgentId = installed.id
                                dismiss()
                                onOpenChatAndCloseParent()
                            } label: {
                                HStack {
                                    Spacer()
                                    Image(systemName: "plus.circle.fill")
                                    Text("Adicionar Agente ao OpenBots")
                                    Spacer()
                                }
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color(hex: 0x071A14))
                                .frame(height: 50)
                                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.openRouterMint))
                            }
                            .buttonStyle(.plain)
                        } else {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Ativar esta Skill em quais agentes?")
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundStyle(AppTheme.textPrimary)

                                VStack(spacing: 0) {
                                    ForEach(Array(store.visibleAgents.enumerated()), id: \.element.id) { idx, ag in
                                        let active = ag.installedSkillSlugs.contains(item.slug)
                                        HStack(spacing: 12) {
                                            AgentAvatarBadge(agent: ag, size: 36)
                                            Text(ag.name)
                                                .font(.system(size: 15, weight: .medium))
                                                .foregroundStyle(AppTheme.textPrimary)
                                            Spacer()
                                            Toggle("", isOn: Binding(
                                                get: { active },
                                                set: { _ in store.toggleSkill(item.slug, on: ag.id) }
                                            ))
                                            .labelsHidden()
                                            .tint(accent)
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)

                                        if idx < store.visibleAgents.count - 1 {
                                            Divider().background(AppTheme.divider).padding(.horizontal, 14)
                                        }
                                    }
                                }
                                .background(
                                    RoundedRectangle(cornerRadius: AppTheme.cardRadius)
                                        .fill(AppTheme.surface)
                                        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.subtleBorder, lineWidth: 0.8))
                                )
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Instruções (SKILL.md)")
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(AppTheme.textSecondary)
                            Text(item.instructions)
                                .font(.system(size: 14))
                                .foregroundStyle(AppTheme.textSecondary)
                                .lineSpacing(3.5)
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: AppTheme.cardRadius)
                                        .fill(AppTheme.surface)
                                )
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle(item.kind == .agent ? "Agente" : "Skill")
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
