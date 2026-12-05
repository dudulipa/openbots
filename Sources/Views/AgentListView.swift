import SwiftUI

struct AgentListView: View {
    @EnvironmentObject private var store: AppStore
    @Binding var navigationPath: NavigationPath
    @FocusState private var isSearchFocused: Bool

    private let pinnedColumns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 4)

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 10)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        if !store.pinnedAgents.isEmpty && store.searchQuery.trimmingCharacters(in: .whitespaces).isEmpty {
                            pinnedGridSection
                                .padding(.horizontal, 16)
                                .padding(.top, 6)
                                .padding(.bottom, 16)
                        }

                        sectionHeader
                            .padding(.horizontal, 18)
                            .padding(.top, 6)
                            .padding(.bottom, 10)

                        if store.filteredAgents.isEmpty && store.pinnedAgents.isEmpty {
                            emptySearchState
                                .padding(.top, 60)
                        } else if store.filteredAgents.isEmpty && !store.searchQuery.isEmpty {
                            emptySearchState
                                .padding(.top, 60)
                        } else {
                            LazyVStack(spacing: 2) {
                                ForEach(store.filteredAgents) { agent in
                                    AgentRowView(agent: agent) {
                                        isSearchFocused = false
                                        navigationPath.append(agent.id)
                                    }
                                    .accessibilityIdentifier("agent_row_\(agent.id)")
                                    .contextMenu {
                                        Button {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                                store.togglePinAgent(agent.id)
                                            }
                                        } label: {
                                            Label(agent.isPinned ? "Desafixar" : "Fixar no topo", systemImage: agent.isPinned ? "pin.slash" : "pin")
                                        }

                                        Button {
                                            store.activeSheet = .agentInfo(agentId: agent.id)
                                        } label: {
                                            Label("Informações do agente", systemImage: "info.circle")
                                        }

                                        Button {
                                            store.activeSheet = .editAgent(agent)
                                        } label: {
                                            Label("Editar aparência", systemImage: "slider.horizontal.3")
                                        }

                                        Button {
                                            store.setAgentHidden(agent.id, hidden: true)
                                        } label: {
                                            Label("Ocultar conversa", systemImage: "eye.slash")
                                        }

                                        Divider()

                                        Button(role: .destructive) {
                                            store.clearConversation(for: agent.id)
                                        } label: {
                                            Label("Limpar conversa", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 8)
                        }
                    }
                    .padding(.bottom, 96)
                }
            }

            VStack {
                Spacer()
                bottomSearchBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
        }
        .navigationBarHidden(true)
    }

    private var pinnedGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Fixados")
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(AppTheme.textSecondary)
                .padding(.leading, 2)

            LazyVGrid(columns: pinnedColumns, spacing: 14) {
                ForEach(store.pinnedAgents) { agent in
                    Button {
                        isSearchFocused = false
                        navigationPath.append(agent.id)
                    } label: {
                        VStack(spacing: 7) {
                            ZStack(alignment: .topTrailing) {
                                AgentAvatarBadge(agent: agent, size: 62)

                                if agent.unreadCount > 0 {
                                    Circle()
                                        .fill(AppTheme.accentBlue)
                                        .frame(width: 12, height: 12)
                                        .overlay(Circle().stroke(AppTheme.background, lineWidth: 2.5))
                                        .offset(x: 2, y: -2)
                                }
                            }

                            Text(agent.name)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("agent_row_\(agent.id)")
                    .contextMenu {
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                store.togglePinAgent(agent.id)
                            }
                        } label: {
                            Label("Desafixar", systemImage: "pin.slash")
                        }
                        Button {
                            store.activeSheet = .agentInfo(agentId: agent.id)
                        } label: {
                            Label("Informações", systemImage: "info.circle")
                        }
                    }
                }
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            GlassCircleButton(systemName: "sidebar.left", iconSize: 17) {
                isSearchFocused = false
                withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                    store.isSidebarOpen = true
                }
            }
            .accessibilityIdentifier("sidebar_open_button")
            .accessibilityLabel("Abrir menu lateral")

            Spacer()

            ActiveModelsPill(activeCount: max(3, store.activeFavoriteModels.count)) {
                isSearchFocused = false
                store.activeSheet = .settings(initialTab: .models)
            }
            .accessibilityIdentifier("topbar_models_pill")
            .accessibilityLabel("Modelos ativos OpenRouter")

            GlassCircleButton(systemName: "plus", iconSize: 18) {
                isSearchFocused = false
                store.activeSheet = .createAgent
            }
            .accessibilityIdentifier("add_agent_button")
            .accessibilityLabel("Criar novo agente")
        }
    }

    private var sectionHeader: some View {
        HStack {
            Menu {
                ForEach(AppStore.AgentFilter.allCases, id: \.self) { filter in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            store.selectedFilter = filter
                        }
                    } label: {
                        if store.selectedFilter == filter {
                            Label(filter.rawValue, systemImage: "checkmark")
                        } else {
                            Text(filter.rawValue)
                        }
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Text(store.selectedFilter.rawValue)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppTheme.textSecondary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .accessibilityIdentifier("agent_filter_menu")

            Spacer()

            Menu {
                Button {
                    store.activeSheet = .createAgent
                } label: {
                    Label("Novo agente", systemImage: "plus.circle")
                }

                Button {
                    store.activeSheet = .createChannel
                } label: {
                    Label("Novo canal (Grupo)", systemImage: "person.3.fill")
                }

                Button {
                    store.activeSheet = .marketplace
                } label: {
                    Label("Explorar Loja de Skills", systemImage: "storefront")
                }

                if !store.hiddenAgents.isEmpty {
                    Button {
                        store.activeSheet = .hiddenChats
                    } label: {
                        Label("Conversas ocultas (\(store.hiddenAgents.count))", systemImage: "eye.slash")
                    }
                }

                Divider()

                Button {
                    store.activeSheet = .settings(initialTab: .overview)
                } label: {
                    Label("Configurações OpenRouter", systemImage: "key.fill")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.vertical, 6)
                    .padding(.leading, 12)
            }
            .accessibilityIdentifier("agent_section_more_menu")
        }
    }

    private var bottomSearchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(AppTheme.textSecondary)

            TextField(
                "",
                text: $store.searchQuery,
                prompt: Text("Pesquise ou digite @ para iniciar um tópico")
                    .foregroundColor(AppTheme.textSecondary)
            )
            .font(.system(size: 15.5))
            .foregroundStyle(AppTheme.textPrimary)
            .focused($isSearchFocused)
            .submitLabel(.search)
            .accessibilityIdentifier("home_search_field")

            if !store.searchQuery.isEmpty {
                Button {
                    store.searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 50)
        .background(
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(AppTheme.surfaceElevated.opacity(0.62))
            }
        )
        .overlay(
            Capsule()
                .stroke(AppTheme.strongBorder, lineWidth: 0.9)
        )
        .shadow(color: Color.black.opacity(0.45), radius: 16, x: 0, y: 6)
    }

    private var emptySearchState: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkle.magnifyingglass")
                .font(.system(size: 30))
                .foregroundStyle(AppTheme.textSecondary)
            Text("Nenhum agente encontrado")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)
            Text("Tente outro termo ou explore novos agentes na Loja OpenBot.")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct AgentRowView: View {
    let agent: Agent
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack(alignment: .bottomTrailing) {
                    AgentAvatarBadge(agent: agent, size: 54)

                    if agent.id == "dados" {
                        Circle()
                            .fill(agent.avatar.color.color.adjustedBrightness(by: -0.35))
                            .frame(width: 17, height: 17)
                            .overlay(
                                Circle()
                                    .stroke(AppTheme.background, lineWidth: 2)
                            )
                            .offset(x: 3, y: 3)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(agent.name)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(1)

                        Spacer()

                        Text(agent.lastDateLabel)
                            .font(.system(size: 13.5, weight: .regular))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    HStack(spacing: 6) {
                        Text(agent.lastMessagePreview)
                            .font(.system(size: 14.5, weight: .regular))
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        if agent.unreadCount > 0 {
                            Spacer(minLength: 4)
                            Circle()
                                .fill(AppTheme.accentBlue)
                                .frame(width: 8, height: 8)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(AgentRowButtonStyle())
    }
}

private struct AgentRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(configuration.isPressed ? AppTheme.surfaceElevated.opacity(0.65) : Color.clear)
            )
            .scaleEffect(configuration.isPressed ? 0.99 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
