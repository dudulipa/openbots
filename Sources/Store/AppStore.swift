import SwiftUI

enum ConnectionStatus: Equatable {
    case idle
    case saved
    case testing
    case connected(latencyMs: Int, modelCount: Int)
    case error(String)

    var badgeText: String {
        switch self {
        case .idle: return "Modo Preview"
        case .saved: return "Chave Salva"
        case .testing: return "Testando..."
        case .connected(let ms, _): return "Conectado · \(ms) ms"
        case .error: return "Verifique a chave"
        }
    }

    var badgeColor: Color {
        switch self {
        case .idle: return AppTheme.textSecondary
        case .saved: return AppTheme.accentBlue
        case .testing: return AppTheme.statusAmber
        case .connected: return AppTheme.statusGreen
        case .error: return AppTheme.statusRed
        }
    }
}

enum ActiveSheet: Identifiable {
    case createAgent
    case editAgent(Agent)
    case settings(initialTab: SettingsFocusSection = .overview)
    case topics
    case usage
    case library

    var id: String {
        switch self {
        case .createAgent: return "createAgent"
        case .editAgent(let agent): return "editAgent-\(agent.id)"
        case .settings(let section): return "settings-\(section.rawValue)"
        case .topics: return "topics"
        case .usage: return "usage"
        case .library: return "library"
        }
    }
}

enum SettingsFocusSection: String {
    case overview
    case models
    case spending
}

@MainActor
final class AppStore: ObservableObject {
    @Published var agents: [Agent] = MockData.initialAgents
    @Published var models: [OpenRouterModel] = MockData.openRouterModels
    @Published var topics: [TopicItem] = MockData.topics
    @Published var memories: [MemoryItem] = MockData.memories

    @Published var defaultModelId: String = "deepseek/deepseek-r1"
    @Published var apiKeyInput: String = ""
    @Published var hasSavedKey: Bool = false
    @Published var connectionStatus: ConnectionStatus = .connected(latencyMs: 142, modelCount: 8)
    @Published var statusMessage: String? = "OpenRouter pronto para a Fase 2 (simulação ativa)"

    // Spending controls (Mock)
    @Published var currentMonthlySpendUSD: Double = 2.57
    @Published var monthlyLimitEnabled: Bool = true
    @Published var monthlyLimitUSD: Double = 20.00
    @Published var inputTokensCount: Int = 1_420_000
    @Published var outputTokensCount: Int = 385_000

    // Navigation & UI state
    @Published var isSidebarOpen: Bool = false
    @Published var activeSheet: ActiveSheet?
    @Published var searchQuery: String = ""
    @Published var selectedFilter: AgentFilter = .all

    private let keychainAccount = "openrouter_api_key"

    enum AgentFilter: String, CaseIterable {
        case all = "Agentes"
        case groups = "Grupos"
        case solo = "Individuais"
    }

    init() {
        if let saved = KeychainHelper.load(account: keychainAccount), !saved.isEmpty {
            self.apiKeyInput = saved
            self.hasSavedKey = true
        }
    }

    var filteredAgents: [Agent] {
        let base: [Agent]
        switch selectedFilter {
        case .all:
            base = agents
        case .groups:
            base = agents.filter { $0.isGroup }
        case .solo:
            base = agents.filter { !$0.isGroup }
        }

        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return base }

        let cleaned = trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed
        guard !cleaned.isEmpty else { return base }

        return base.filter {
            $0.name.localizedCaseInsensitiveContains(cleaned) ||
            $0.lastMessagePreview.localizedCaseInsensitiveContains(cleaned)
        }
    }

    var unreadTopicsCount: Int {
        topics.filter { $0.isUnread }.count
    }

    var activeFavoriteModels: [OpenRouterModel] {
        models.filter { $0.isFavorite }
    }

    var formattedSpendBRLStyle: String {
        let formatted = String(format: "%.2f", currentMonthlySpendUSD).replacingOccurrences(of: ".", with: ",")
        return "US$ \(formatted)"
    }

    var formattedLimitBRLStyle: String {
        let formatted = String(format: "%.2f", monthlyLimitUSD).replacingOccurrences(of: ".", with: ",")
        return "US$ \(formatted)"
    }

    var spendProgress: Double {
        guard monthlyLimitUSD > 0 else { return 0 }
        return min(1.0, currentMonthlySpendUSD / monthlyLimitUSD)
    }

    func model(for id: String) -> OpenRouterModel {
        models.first(where: { $0.id == id }) ?? models[0]
    }

    func agent(for id: String) -> Agent? {
        agents.first(where: { $0.id == id })
    }

    func saveAgent(
        existingId: String?,
        name: String,
        avatar: AvatarSpec,
        systemPrompt: String,
        modelId: String,
        temperature: Double
    ) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmedName.isEmpty ? "Novo Agente" : trimmedName
        let selectedModel = model(for: modelId)
        let subtitle = "Chat principal · \(selectedModel.name)"

        if let existingId, let index = agents.firstIndex(where: { $0.id == existingId }) {
            agents[index].name = finalName
            agents[index].avatar = avatar
            agents[index].systemPrompt = systemPrompt
            agents[index].modelId = modelId
            agents[index].temperature = temperature
            agents[index].subtitle = agents[index].isGroup ? agents[index].subtitle : subtitle
        } else {
            let newAgent = Agent(
                id: "agent-\(UUID().uuidString.prefix(8).lowercased())",
                name: finalName,
                subtitle: subtitle,
                avatar: avatar,
                groupAvatars: nil,
                systemPrompt: systemPrompt.isEmpty
                    ? "Ajude o usuário de forma clara e direta em português."
                    : systemPrompt,
                modelId: modelId,
                temperature: temperature,
                lastMessagePreview: "Pronto para conversar — mande sua primeira mensagem!",
                lastDateLabel: "Agora",
                unreadCount: 0,
                messages: [
                    ChatMessage(
                        sender: .assistant,
                        text: "Olá! Sou \(finalName). Já estou configurado com \(selectedModel.name). Como posso te ajudar hoje?",
                        timestampLabel: "Agora",
                        reasoning: ReasoningStep(
                            durationSeconds: 1,
                            stepCount: 1,
                            content: "Agente \(finalName) inicializado com instruções personalizadas e pronto para responder em português."
                        )
                    )
                ],
                isShowingThinkingIndicator: false,
                liveThinkingPreview: "Analisando sua pergunta..."
            )
            agents.insert(newAgent, at: 1)
        }
    }

    func sendMessage(text: String, to agentId: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = agents.firstIndex(where: { $0.id == agentId }) else {
            return
        }

        let userMsg = ChatMessage(sender: .user, text: trimmed)
        agents[index].messages.append(userMsg)
        agents[index].lastMessagePreview = trimmed
        agents[index].lastDateLabel = "Agora"
        agents[index].isShowingThinkingIndicator = true
        agents[index].liveThinkingPreview = "Analisando pedido com \(model(for: agents[index].modelId).name)..."

        let currentModel = model(for: agents[index].modelId)
        let agentName = agents[index].name

        Task {
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            guard let updatedIdx = self.agents.firstIndex(where: { $0.id == agentId }) else { return }
            self.agents[updatedIdx].isShowingThinkingIndicator = false

            let reply = ChatMessage(
                sender: .assistant,
                text: "Recebi sua mensagem sobre \"\(trimmed)\"! Esta é uma resposta simulada da Fase 1 (Design-First) usando o perfil visual de \(agentName) com \(currentModel.name).",
                reasoning: ReasoningStep(
                    durationSeconds: 2,
                    stepCount: 2,
                    content: "1. Li a mensagem do usuário e apliquei o contexto do agente \(agentName).\n2. Como estamos na Fase 1 (sem chamadas reais ao OpenRouter), montei uma prévia realista para validar a experiência de leitura e o bloco de raciocínio."
                )
            )
            self.agents[updatedIdx].messages.append(reply)
            self.agents[updatedIdx].lastMessagePreview = reply.text
        }
    }

    func stopThinking(for agentId: String) {
        guard let index = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[index].isShowingThinkingIndicator = false
    }

    func clearConversation(for agentId: String) {
        guard let index = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[index].messages = []
        agents[index].isShowingThinkingIndicator = false
        agents[index].lastMessagePreview = "Conversa limpa"
    }

    func toggleFavorite(modelId: String) {
        guard let index = models.firstIndex(where: { $0.id == modelId }) else { return }
        models[index].isFavorite.toggle()
    }

    func selectDefaultModel(_ modelId: String) {
        defaultModelId = modelId
    }

    func saveApiKeySecurely() {
        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            connectionStatus = .error("Cole sua chave sk-or-v1-... antes de salvar.")
            statusMessage = "Informe uma chave válida para proteger no Keychain."
            return
        }

        _ = KeychainHelper.save(trimmed, account: keychainAccount)
        hasSavedKey = true
        connectionStatus = .saved
        statusMessage = "Chave salva com criptografia no Keychain do iPhone."
    }

    func testOpenRouterConnection() {
        connectionStatus = .testing
        statusMessage = "Verificando rota OpenRouter (simulação Fase 1)..."

        Task {
            try? await Task.sleep(nanoseconds: 650_000_000)
            let trimmed = self.apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty || trimmed.hasPrefix("sk-or-") {
                self.connectionStatus = .connected(latencyMs: 128, modelCount: self.models.count)
                self.statusMessage = trimmed.isEmpty
                    ? "Conexão simulada validada · \(self.models.count) modelos no catálogo."
                    : "Chave com formato válido · Latência simulada de 128 ms."
            } else {
                self.connectionStatus = .error("Formato inválido")
                self.statusMessage = "As chaves do OpenRouter começam com sk-or-v1-..."
            }
        }
    }
}
