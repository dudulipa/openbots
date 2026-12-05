import SwiftUI

struct AgentInfoSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let agentId: String

    private var agent: Agent? {
        store.agent(for: agentId)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                if let agent {
                    let accent = agent.avatar.color.color
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            heroSection(agent: agent, accent: accent)
                            quickActionsRow(agent: agent, accent: accent)
                            brainCard(agent: agent, accent: accent)
                            skillsCard(agent: agent, accent: accent)
                            appearanceCard(agent: agent, accent: accent)
                            agentUsageCard(agent: agent, accent: accent)

                            if !agent.systemPrompt.isEmpty {
                                promptPreviewCard(agent: agent)
                            }

                            if store.agents.count > 1 {
                                Button(role: .destructive) {
                                    store.deleteAgent(agentId: agent.id)
                                    dismiss()
                                } label: {
                                    HStack {
                                        Spacer()
                                        Label(agent.isGroup ? "Excluir canal" : "Excluir agente", systemImage: "trash")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(AppTheme.statusRed)
                                        Spacer()
                                    }
                                    .frame(height: 48)
                                    .background(
                                        RoundedRectangle(cornerRadius: AppTheme.controlRadius, style: .continuous)
                                            .fill(AppTheme.statusRed.opacity(0.12))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: AppTheme.controlRadius, style: .continuous)
                                                    .stroke(AppTheme.statusRed.opacity(0.32), lineWidth: 0.8)
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(18)
                        .padding(.bottom, 24)
                    }
                }
            }
            .navigationTitle("Informações")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.textPrimary)
                }
                if let agent {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Editar") {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                store.activeSheet = .editAgent(agent)
                            }
                        }
                        .foregroundStyle(agent.avatar.color.color)
                        .fontWeight(.semibold)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func heroSection(agent: Agent, accent: Color) -> some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [accent.opacity(0.35), Color.clear],
                            center: .center,
                            startRadius: 8,
                            endRadius: 82
                        )
                    )
                    .frame(width: 150, height: 150)

                AgentAvatarBadge(agent: agent, size: 88)
            }

            VStack(spacing: 4) {
                Text(agent.name)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(agent.isGroup ? agent.subtitle : store.model(for: agent.modelId).name)
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func quickActionsRow(agent: Agent, accent: Color) -> some View {
        HStack(spacing: 10) {
            quickPill(
                icon: agent.isPinned ? "pin.slash.fill" : "pin.fill",
                label: agent.isPinned ? "Desafixar" : "Fixar",
                tint: accent
            ) {
                store.togglePinAgent(agent.id)
            }

            quickPill(
                icon: "slider.horizontal.3",
                label: "Aparência",
                tint: accent
            ) {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    store.activeSheet = .editAgent(agent)
                }
            }

            quickPill(
                icon: "eye.slash",
                label: "Ocultar",
                tint: AppTheme.textSecondary
            ) {
                store.setAgentHidden(agent.id, hidden: true)
                dismiss()
            }

            quickPill(
                icon: "trash",
                label: "Limpar",
                tint: AppTheme.statusRed
            ) {
                store.clearConversation(for: agent.id)
            }
        }
    }

    private func quickPill(icon: String, label: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(tint)
                Text(label)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(cardBg)
        }
        .buttonStyle(.plain)
    }

    private func brainCard(agent: Agent, accent: Color) -> some View {
        let primaryModel = store.model(for: agent.modelId)
        let backupModel = agent.backupModelId.map { store.model(for: $0) }

        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Cérebro OpenRouter")

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Modelo principal")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(primaryModel.pricePerMillion)
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Menu {
                        ForEach(store.models) { model in
                            Button {
                                store.changeAgentModel(agentId: agent.id, modelId: model.id)
                            } label: {
                                if model.id == agent.modelId {
                                    Label(model.name, systemImage: "checkmark")
                                } else {
                                    Text("\(model.name) · \(model.pricePerMillion)")
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(primaryModel.name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(accent)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                }
                .padding(14)

                Divider().background(AppTheme.divider).padding(.horizontal, 14)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Modelo reserva (Fallback)")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Usado automaticamente se o principal falhar")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Menu {
                        Button("Nenhum") {
                            store.changeAgentBackupModel(agentId: agent.id, modelId: nil)
                        }
                        ForEach(store.models) { model in
                            Button {
                                store.changeAgentBackupModel(agentId: agent.id, modelId: model.id)
                            } label: {
                                if model.id == agent.backupModelId {
                                    Label(model.name, systemImage: "checkmark")
                                } else {
                                    Text("\(model.name) · \(model.pricePerMillion)")
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(backupModel?.name ?? "Desativado")
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(backupModel != nil ? AppTheme.textPrimary : AppTheme.textSecondary)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                }
                .padding(14)
            }
            .background(cardBg)
        }
    }

    private func skillsCard(agent: Agent, accent: Color) -> some View {
        let allSkills = MarketplaceCatalog.items.filter { $0.kind == .skill }

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                sectionTitle("Skills instaladas (\(agent.installedSkillSlugs.count))")
                Spacer()
                Button("Abrir Loja") {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        store.activeSheet = .marketplace
                    }
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(accent)
            }

            VStack(spacing: 0) {
                ForEach(Array(allSkills.enumerated()), id: \.element.id) { idx, skill in
                    let isInstalled = agent.installedSkillSlugs.contains(skill.slug)
                    HStack(spacing: 12) {
                        Image(systemName: skill.iconSymbol)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color(hex: skill.accentHex))
                            .frame(width: 28, height: 28)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: skill.accentHex).opacity(0.15)))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(skill.name)
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(skill.tagline)
                                .font(.system(size: 12))
                                .foregroundStyle(AppTheme.textSecondary)
                                .lineLimit(1)
                        }

                        Spacer()

                        Toggle("", isOn: Binding(
                            get: { isInstalled },
                            set: { _ in store.toggleSkill(skill.slug, on: agent.id) }
                        ))
                        .labelsHidden()
                        .tint(accent)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)

                    if idx < allSkills.count - 1 {
                        Divider().background(AppTheme.divider).padding(.horizontal, 14)
                    }
                }
            }
            .background(cardBg)
        }
    }

    private func appearanceCard(agent: Agent, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Aparência do chat")
            Toggle(isOn: Binding(
                get: { agent.useTintedBackdrop },
                set: { _ in store.toggleTintedBackdrop(for: agent.id) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Fundo tingido na cor do agente")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Aplica um tom escuro sutil combinando com o avatar")
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .tint(accent)
            .padding(14)
            .background(cardBg)
        }
    }

    private func agentUsageCard(agent: Agent, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Uso deste agente (OpenRouter)")
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Gasto estimado")
                        .font(.system(size: 12.5))
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(store.formatUSD(agent.totalSpendUSD))
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("Tokens totais")
                        .font(.system(size: 12.5))
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(store.formatTokens(agent.totalTokens))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(accent)
                }
            }
            .padding(14)
            .background(cardBg)
        }
    }

    private func promptPreviewCard(agent: Agent) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Instruções (System Prompt)")
            Text(agent.systemPrompt)
                .font(.system(size: 13.5))
                .foregroundStyle(AppTheme.textSecondary)
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(cardBg)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13.5, weight: .medium))
            .foregroundStyle(AppTheme.textSecondary)
            .padding(.leading, 4)
    }

    private var cardBg: some View {
        RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
            .fill(AppTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                    .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
            )
    }
}
