import SwiftUI

struct RoutinesSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var isCreating = false
    @State private var title = ""
    @State private var selectedAgentId = "chefe"
    @State private var scheduleText = "todo dia às 09:00"
    @State private var prompt = ""

    private let schedulePresets = ["todo dia às 08:00", "seg. às 09:00", "sex. às 17:00", "todo dia 01 às 09:00"]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Agende prompts recorrentes para seus agentes e execute qualquer rotina sob demanda com um toque via OpenRouter.")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.textSecondary)

                        if isCreating {
                            createRoutineCard
                        }

                        ForEach(store.routines) { routine in
                            let targetAgent = store.agent(for: routine.agentId) ?? store.agents[0]
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 12) {
                                    AgentAvatarBadge(agent: targetAgent, size: 42)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(routine.title)
                                            .font(.system(size: 15.5, weight: .semibold))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        HStack(spacing: 6) {
                                            Text(targetAgent.name)
                                                .foregroundStyle(targetAgent.avatar.color.color)
                                            Text("·")
                                                .foregroundStyle(AppTheme.textTertiary)
                                            Text(routine.scheduleSummary)
                                                .foregroundStyle(AppTheme.textSecondary)
                                        }
                                        .font(.system(size: 12.5, weight: .medium))
                                    }

                                    Spacer()

                                    Toggle("", isOn: Binding(
                                        get: { routine.isEnabled },
                                        set: { _ in store.toggleRoutine(id: routine.id) }
                                    ))
                                    .labelsHidden()
                                    .tint(AppTheme.openRouterMint)
                                }

                                Text(routine.prompt)
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .lineLimit(3)

                                HStack {
                                    if let lastRun = routine.lastRunLabel {
                                        Text(lastRun)
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.textTertiary)
                                    }

                                    Spacer()

                                    Button(role: .destructive) {
                                        store.deleteRoutine(id: routine.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 13))
                                            .foregroundStyle(AppTheme.textTertiary)
                                            .padding(6)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        store.runRoutineNow(routine)
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: "play.fill")
                                                .font(.system(size: 11))
                                            Text("Executar agora")
                                                .font(.system(size: 13, weight: .semibold))
                                        }
                                        .foregroundStyle(Color(hex: 0x071A14))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(Capsule().fill(AppTheme.openRouterMint))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(14)
                            .background(cardBg)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Agenda & Rotinas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.textPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            isCreating.toggle()
                        }
                    } label: {
                        Image(systemName: isCreating ? "xmark" : "plus")
                            .foregroundStyle(AppTheme.openRouterMint)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if store.agent(for: selectedAgentId) == nil, let first = store.agents.first {
                selectedAgentId = first.id
            }
        }
    }

    private var createRoutineCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Nova rotina")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)

            TextField("", text: $title, prompt: Text("Nome (ex: Briefing matinal)").foregroundColor(AppTheme.textTertiary))
                .font(.system(size: 15))
                .foregroundStyle(AppTheme.textPrimary)
                .padding(11)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.background))

            HStack {
                Text("Agente")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Picker("Agente", selection: $selectedAgentId) {
                    ForEach(store.visibleAgents) { ag in
                        Text(ag.name).tag(ag.id)
                    }
                }
                .tint(AppTheme.openRouterMint)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(schedulePresets, id: \.self) { preset in
                        let active = scheduleText == preset
                        Button {
                            scheduleText = preset
                        } label: {
                            Text(preset)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(active ? Color(hex: 0x071A14) : AppTheme.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(active ? AppTheme.openRouterMint : AppTheme.background))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            TextField(
                "",
                text: $prompt,
                prompt: Text("O que o agente deve fazer quando rodar...").foregroundColor(AppTheme.textTertiary),
                axis: .vertical
            )
            .font(.system(size: 14))
            .foregroundStyle(AppTheme.textPrimary)
            .lineLimit(2...4)
            .padding(11)
            .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.background))

            HStack {
                Spacer()
                Button("Salvar Rotina") {
                    store.addRoutine(
                        title: title,
                        agentId: selectedAgentId,
                        scheduleSummary: scheduleText,
                        prompt: prompt
                    )
                    title = ""
                    prompt = ""
                    isCreating = false
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(hex: 0x071A14))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(AppTheme.openRouterMint))
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || prompt.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                .fill(AppTheme.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                        .stroke(AppTheme.openRouterMint.opacity(0.45), lineWidth: 1)
                )
        )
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
