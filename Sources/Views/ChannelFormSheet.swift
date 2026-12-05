import SwiftUI

struct ChannelFormSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var instructions: String = ""
    @State private var selectedMemberIds: Set<String> = []

    private var soloAgents: [Agent] {
        store.visibleAgents.filter { !$0.isGroup }
    }

    private var previewAvatars: [AvatarSpec] {
        let chosen = soloAgents.filter { selectedMemberIds.contains($0.id) }
        if chosen.isEmpty {
            return Array(soloAgents.prefix(3).map(\.avatar))
        }
        return Array(chosen.prefix(4).map(\.avatar))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(spacing: 10) {
                            AgentClusterAvatarView(avatars: previewAvatars, size: 92)
                            Text("Reúna agentes para trabalharem juntos no mesmo chat")
                                .font(.system(size: 13.5))
                                .foregroundStyle(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)

                        VStack(alignment: .leading, spacing: 8) {
                            label("Nome do canal")
                            TextField(
                                "",
                                text: $name,
                                prompt: Text("Ex: Lançamento App, Viagem Europa...").foregroundColor(AppTheme.textSecondary)
                            )
                            .font(.system(size: 16))
                            .foregroundStyle(AppTheme.textPrimary)
                            .padding(.horizontal, 16)
                            .frame(height: 50)
                            .background(cardBg)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            label("Escolha os agentes (\(selectedMemberIds.count) selecionados)")
                            VStack(spacing: 0) {
                                ForEach(Array(soloAgents.enumerated()), id: \.element.id) { idx, agent in
                                    let isSelected = selectedMemberIds.contains(agent.id)
                                    Button {
                                        if isSelected {
                                            selectedMemberIds.remove(agent.id)
                                        } else {
                                            selectedMemberIds.insert(agent.id)
                                        }
                                    } label: {
                                        HStack(spacing: 12) {
                                            ProceduralAvatarView(spec: agent.avatar, size: 38)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(agent.name)
                                                    .font(.system(size: 15.5, weight: .semibold))
                                                    .foregroundStyle(AppTheme.textPrimary)
                                                Text(store.model(for: agent.modelId).name)
                                                    .font(.system(size: 12.5))
                                                    .foregroundStyle(AppTheme.textSecondary)
                                            }
                                            Spacer()
                                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                                .font(.system(size: 21))
                                                .foregroundStyle(isSelected ? AppTheme.openRouterMint : AppTheme.textTertiary)
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 11)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)

                                    if idx < soloAgents.count - 1 {
                                        Divider().background(AppTheme.divider).padding(.horizontal, 14)
                                    }
                                }
                            }
                            .background(cardBg)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            label("Objetivo do canal (opcional)")
                            ZStack(alignment: .topLeading) {
                                if instructions.isEmpty {
                                    Text("Descreva o projeto ou contexto que todos os agentes do canal devem seguir.")
                                        .font(.system(size: 15))
                                        .foregroundStyle(AppTheme.textSecondary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 12)
                                }
                                TextEditor(text: $instructions)
                                    .font(.system(size: 15))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .scrollContentBackground(.hidden)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .frame(minHeight: 96)
                            }
                            .background(cardBg)
                        }
                    }
                    .padding(18)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("Novo canal (Grupo)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Criar") {
                        let orderedIds = soloAgents.map(\.id).filter { selectedMemberIds.contains($0) }
                        store.createChannel(name: name, memberIds: orderedIds, instructions: instructions)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(selectedMemberIds.count >= 2 ? AppTheme.openRouterMint : AppTheme.textTertiary)
                    .disabled(selectedMemberIds.count < 2)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if selectedMemberIds.isEmpty {
                selectedMemberIds = Set(soloAgents.prefix(2).map(\.id))
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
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
