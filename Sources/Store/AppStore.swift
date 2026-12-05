import SwiftUI

enum ConnectionStatus: Equatable {
    case idle
    case saved
    case testing
    case connected(latencyMs: Int, modelCount: Int)
    case error(String)

    var badgeText: String {
        switch self {
        case .idle: return "Sem chave"
        case .saved: return "Chave Salva"
        case .testing: return "Testando..."
        case .connected(let ms, _): return "Conectado · \(ms) ms"
        case .error: return "Erro na chave"
        }
    }

    var badgeColor: Color {
        switch self {
        case .idle: return AppTheme.statusAmber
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
    @Published var connectionStatus: ConnectionStatus = .idle
    @Published var statusMessage: String? = "Cole sua chave sk-or-v1-... para ativar respostas reais do OpenRouter."
    @Published var isRefreshingModels: Bool = false

    // Spending controls
    @Published var currentMonthlySpendUSD: Double = 0.0
    @Published var monthlyLimitEnabled: Bool = true
    @Published var monthlyLimitUSD: Double = 20.00
    @Published var inputTokensCount: Int = 0
    @Published var outputTokensCount: Int = 0
    @Published var dailySpend: [DailySpendEntry] = AppStore.defaultDailySpend(mockValues: false)

    // Navigation & UI state
    @Published var isSidebarOpen: Bool = false
    @Published var activeSheet: ActiveSheet?
    @Published var searchQuery: String = ""
    @Published var selectedFilter: AgentFilter = .all
    @Published var streamingAgentIds: Set<String> = []

    let isUITesting: Bool
    private let keychainAccount = "openrouter_api_key"
    private var activeStreamTasks: [String: Task<Void, Never>] = [:]

    func isAgentBusy(_ agentId: String) -> Bool {
        streamingAgentIds.contains(agentId) || (agent(for: agentId)?.isShowingThinkingIndicator ?? false)
    }

    enum AgentFilter: String, CaseIterable {
        case all = "Agentes"
        case groups = "Grupos"
        case solo = "Individuais"
    }

    init() {
        let uiTesting = ProcessInfo.processInfo.arguments.contains("-UITesting")
        self.isUITesting = uiTesting

        if uiTesting {
            // Deterministic preview state for automated CI design screenshots
            self.currentMonthlySpendUSD = 2.57
            self.inputTokensCount = 1_420_000
            self.outputTokensCount = 385_000
            self.dailySpend = AppStore.defaultDailySpend(mockValues: true)
            self.connectionStatus = .connected(latencyMs: 142, modelCount: MockData.openRouterModels.count)
            self.statusMessage = "OpenRouter conectado · \(MockData.openRouterModels.count) modelos prontos."
            return
        }

        // Load persisted data if available
        if let savedState = LocalPersistence.load() {
            self.agents = savedState.agents.map { agent in
                var clean = agent
                clean.isShowingThinkingIndicator = false
                return clean
            }
            if !savedState.models.isEmpty {
                self.models = savedState.models
            }
            self.topics = savedState.topics
            self.memories = savedState.memories
            self.defaultModelId = savedState.defaultModelId
            self.currentMonthlySpendUSD = savedState.currentMonthlySpendUSD
            self.monthlyLimitEnabled = savedState.monthlyLimitEnabled
            self.monthlyLimitUSD = savedState.monthlyLimitUSD
            self.inputTokensCount = savedState.inputTokensCount
            self.outputTokensCount = savedState.outputTokensCount
            if !savedState.dailySpend.isEmpty {
                self.dailySpend = savedState.dailySpend
            }
        } else {
            // Fresh install on real iPhone: turn off mock "Pensando..." indicator on Guru
            self.agents = MockData.initialAgents.map { agent in
                var clean = agent
                clean.isShowingThinkingIndicator = false
                return clean
            }
            self.dailySpend = AppStore.defaultDailySpend(mockValues: false)
        }

        // Load encrypted API key from iOS Keychain
        if let savedKey = KeychainHelper.load(account: keychainAccount), !savedKey.isEmpty {
            self.apiKeyInput = savedKey
            self.hasSavedKey = true
            self.connectionStatus = .saved
            self.statusMessage = "Chave carregada com segurança do Keychain."
        }
    }

    static func defaultDailySpend(mockValues: Bool) -> [DailySpendEntry] {
        let days = ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"]
        let amounts: [Double] = mockValues
            ? [0.32, 0.51, 0.28, 0.64, 0.43, 0.21, 0.18]
            : [0, 0, 0, 0, 0, 0, 0]
        return zip(days, amounts).map { day, val in
            DailySpendEntry(id: day, dayLabel: day, amountUSD: val)
        }
    }

    // MARK: - Computed Properties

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

    var formattedTokenSummary: String {
        "\(formatTokens(inputTokensCount)) in · \(formatTokens(outputTokensCount)) out"
    }

    var spendProgress: Double {
        guard monthlyLimitUSD > 0 else { return 0 }
        return min(1.0, currentMonthlySpendUSD / monthlyLimitUSD)
    }

    var sidebarConnectionSubtitle: String {
        if isUITesting { return "OpenRouter • Local" }
        switch connectionStatus {
        case .connected: return "OpenRouter • Conectado"
        case .saved: return "OpenRouter • Chave ativa"
        case .testing: return "OpenRouter • Conectando..."
        case .error: return "OpenRouter • Verificar chave"
        case .idle: return "OpenRouter • Sem chave"
        }
    }

    var sidebarStatusDotColor: Color {
        if isUITesting { return AppTheme.statusGreen }
        switch connectionStatus {
        case .connected, .saved: return AppTheme.statusGreen
        case .testing, .idle: return AppTheme.statusAmber
        case .error: return AppTheme.statusRed
        }
    }

    private var activeApiKey: String {
        let saved = KeychainHelper.load(account: keychainAccount) ?? ""
        if !saved.isEmpty { return saved }
        return apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func model(for id: String) -> OpenRouterModel {
        models.first(where: { $0.id == id }) ?? models[0]
    }

    func agent(for id: String) -> Agent? {
        agents.first(where: { $0.id == id })
    }

    // MARK: - Persistence

    func persistState() {
        guard !isUITesting else { return }
        let snapshot = PersistedAppState(
            agents: agents,
            models: models,
            topics: topics,
            memories: memories,
            defaultModelId: defaultModelId,
            currentMonthlySpendUSD: currentMonthlySpendUSD,
            monthlyLimitEnabled: monthlyLimitEnabled,
            monthlyLimitUSD: monthlyLimitUSD,
            inputTokensCount: inputTokensCount,
            outputTokensCount: outputTokensCount,
            dailySpend: dailySpend
        )
        LocalPersistence.save(snapshot)
    }

    // MARK: - Agent CRUD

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
                    ? "Ajude o usuário de forma clara, prática e direta em português do Brasil."
                    : systemPrompt,
                modelId: modelId,
                temperature: temperature,
                lastMessagePreview: "Pronto para conversar com \(selectedModel.name)!",
                lastDateLabel: "Agora",
                unreadCount: 0,
                messages: [],
                isShowingThinkingIndicator: false,
                liveThinkingPreview: "Analisando sua pergunta..."
            )
            agents.insert(newAgent, at: min(1, agents.count))
        }
        persistState()
    }

    func changeAgentModel(agentId: String, modelId: String) {
        guard let index = agents.firstIndex(where: { $0.id == agentId }) else { return }
        let selectedModel = model(for: modelId)
        agents[index].modelId = modelId
        if !agents[index].isGroup {
            agents[index].subtitle = "Chat principal · \(selectedModel.name)"
        }
        persistState()
    }

    func deleteAgent(agentId: String) {
        guard agents.count > 1 else { return }
        stopThinking(for: agentId)
        agents.removeAll(where: { $0.id == agentId })
        persistState()
    }

    func clearConversation(for agentId: String) {
        stopThinking(for: agentId)
        guard let index = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[index].messages = []
        agents[index].isShowingThinkingIndicator = false
        agents[index].lastMessagePreview = "Conversa limpa"
        persistState()
    }

    // MARK: - Real OpenRouter Streaming Chat

    func sendMessage(text: String, to agentId: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = agents.firstIndex(where: { $0.id == agentId }) else {
            return
        }

        // Cancel any previous in-flight stream for this agent
        activeStreamTasks[agentId]?.cancel()

        let nowStamp = formattedCurrentTime()
        let shouldShowStamp = agents[index].messages.isEmpty
        let userMsg = ChatMessage(
            sender: .user,
            text: trimmed,
            timestampLabel: shouldShowStamp ? nowStamp : nil
        )
        agents[index].messages.append(userMsg)
        agents[index].lastMessagePreview = trimmed
        agents[index].lastDateLabel = "Agora"
        agents[index].unreadCount = 0

        let apiKey = activeApiKey
        guard !apiKey.isEmpty else {
            let guideMsg = ChatMessage(
                sender: .assistant,
                text: "Para receber respostas reais de IA, cole sua chave do OpenRouter (sk-or-v1-...) na tela de Configurações.",
                isError: true
            )
            agents[index].messages.append(guideMsg)
            agents[index].lastMessagePreview = "Configure sua chave do OpenRouter"
            persistState()
            return
        }

        if monthlyLimitEnabled && currentMonthlySpendUSD >= monthlyLimitUSD {
            let limitMsg = ChatMessage(
                sender: .assistant,
                text: OpenRouterError.monthlyLimitReached(limitFormatted: formattedLimitBRLStyle).localizedDescription,
                isError: true
            )
            agents[index].messages.append(limitMsg)
            persistState()
            return
        }

        let currentAgent = agents[index]
        let selectedModel = model(for: currentAgent.modelId)
        let payloadMessages = buildPayloadMessages(for: currentAgent)

        agents[index].isShowingThinkingIndicator = true
        agents[index].liveThinkingPreview = "Conectando ao \(selectedModel.name) via OpenRouter..."
        streamingAgentIds.insert(agentId)
        persistState()

        let assistantMessageId = UUID()
        let startTime = Date()

        let task = Task { [weak self] in
            guard let self else { return }

            var reasoningBuffer = ""
            var contentBuffer = ""
            var hasInsertedAssistantBubble = false
            var thinkingEndTime: Date?
            var finalUsage: OpenRouterUsageSnapshot?

            do {
                let stream = OpenRouterService.shared.streamChatCompletion(
                    apiKey: apiKey,
                    modelId: currentAgent.modelId,
                    messages: payloadMessages,
                    temperature: currentAgent.temperature
                )

                for try await event in stream {
                    if Task.isCancelled { break }

                    switch event {
                    case .reasoningDelta(let chunk):
                        reasoningBuffer += chunk
                        if let idx = self.agents.firstIndex(where: { $0.id == agentId }) {
                            self.agents[idx].liveThinkingPreview = reasoningBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
                        }

                    case .contentDelta(let chunk):
                        if thinkingEndTime == nil {
                            thinkingEndTime = Date()
                        }
                        contentBuffer += chunk

                        guard let idx = self.agents.firstIndex(where: { $0.id == agentId }) else { continue }
                        let reasoningStep = self.makeReasoningStep(
                            text: reasoningBuffer,
                            start: startTime,
                            end: thinkingEndTime ?? Date()
                        )

                        if !hasInsertedAssistantBubble {
                            hasInsertedAssistantBubble = true
                            self.agents[idx].isShowingThinkingIndicator = false
                            let newMsg = ChatMessage(
                                id: assistantMessageId,
                                sender: .assistant,
                                text: contentBuffer,
                                reasoning: reasoningStep,
                                speakerName: currentAgent.isGroup ? "Chefe" : nil
                            )
                            self.agents[idx].messages.append(newMsg)
                        } else if let msgIdx = self.agents[idx].messages.firstIndex(where: { $0.id == assistantMessageId }) {
                            self.agents[idx].messages[msgIdx].text = contentBuffer
                            if let step = reasoningStep {
                                self.agents[idx].messages[msgIdx].reasoning = step
                            }
                        }

                    case .usage(let usage):
                        finalUsage = usage
                    }
                }

                // Finalize stream cleanly
                if let idx = self.agents.firstIndex(where: { $0.id == agentId }) {
                    self.agents[idx].isShowingThinkingIndicator = false

                    let cleanedContent = contentBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
                    let reasoningStep = self.makeReasoningStep(
                        text: reasoningBuffer,
                        start: startTime,
                        end: thinkingEndTime ?? Date()
                    )

                    if !cleanedContent.isEmpty {
                        if !hasInsertedAssistantBubble {
                            let finalMsg = ChatMessage(
                                id: assistantMessageId,
                                sender: .assistant,
                                text: cleanedContent,
                                reasoning: reasoningStep,
                                speakerName: currentAgent.isGroup ? "Chefe" : nil
                            )
                            self.agents[idx].messages.append(finalMsg)
                        } else if let msgIdx = self.agents[idx].messages.firstIndex(where: { $0.id == assistantMessageId }) {
                            self.agents[idx].messages[msgIdx].text = cleanedContent
                            if let step = reasoningStep {
                                self.agents[idx].messages[msgIdx].reasoning = step
                            }
                        }
                        self.agents[idx].lastMessagePreview = cleanedContent
                        self.agents[idx].lastDateLabel = "Agora"
                    } else if !Task.isCancelled {
                        let emptyErr = ChatMessage(
                            sender: .assistant,
                            text: "O modelo \(selectedModel.name) não retornou texto desta vez. Tente enviar novamente ou escolher outro modelo.",
                            reasoning: reasoningStep,
                            isError: true
                        )
                        self.agents[idx].messages.append(emptyErr)
                    }

                    // Record real token usage & cost
                    let promptTokens = finalUsage?.promptTokens ?? max(1, payloadMessages.reduce(0) { $0 + $1.content.count } / 4)
                    let completionTokens = finalUsage?.completionTokens ?? max(1, (cleanedContent.count + reasoningBuffer.count) / 4)
                    let cost = finalUsage?.costUSD ?? selectedModel.estimatedCostUSD(
                        promptTokens: promptTokens,
                        completionTokens: completionTokens
                    )
                    self.recordUsage(promptTokens: promptTokens, completionTokens: completionTokens, costUSD: cost)
                    self.connectionStatus = .connected(
                        latencyMs: max(40, Int((thinkingEndTime ?? Date()).timeIntervalSince(startTime) * 1000)),
                        modelCount: self.models.count
                    )
                    self.persistState()
                }
            } catch {
                if !Task.isCancelled, let idx = self.agents.firstIndex(where: { $0.id == agentId }) {
                    self.agents[idx].isShowingThinkingIndicator = false
                    let errorMsg = ChatMessage(
                        sender: .assistant,
                        text: error.localizedDescription,
                        isError: true
                    )
                    self.agents[idx].messages.append(errorMsg)
                    self.agents[idx].lastMessagePreview = "Erro ao responder"
                    if case OpenRouterError.invalidApiKey = error {
                        self.connectionStatus = .error("Chave inválida")
                    }
                    self.persistState()
                }
            }

            self.activeStreamTasks[agentId] = nil
            self.streamingAgentIds.remove(agentId)
        }

        activeStreamTasks[agentId] = task
    }

    func stopThinking(for agentId: String) {
        activeStreamTasks[agentId]?.cancel()
        activeStreamTasks[agentId] = nil
        streamingAgentIds.remove(agentId)
        guard let index = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[index].isShowingThinkingIndicator = false
        persistState()
    }

    // MARK: - OpenRouter Key, Connection & Catalog

    func toggleFavorite(modelId: String) {
        guard let index = models.firstIndex(where: { $0.id == modelId }) else { return }
        models[index].isFavorite.toggle()
        persistState()
    }

    func selectDefaultModel(_ modelId: String) {
        defaultModelId = modelId
        persistState()
    }

    func saveApiKeySecurely() {
        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            connectionStatus = .error("Chave vazia")
            statusMessage = "Cole sua chave sk-or-v1-... antes de salvar."
            return
        }

        let ok = KeychainHelper.save(trimmed, account: keychainAccount)
        if ok {
            hasSavedKey = true
            connectionStatus = .saved
            statusMessage = "Chave salva com criptografia no Keychain. Validando conexão..."
            testOpenRouterConnection()
        } else {
            connectionStatus = .error("Erro no Keychain")
            statusMessage = "Não foi possível salvar no Keychain deste aparelho."
        }
    }

    func removeApiKey() {
        KeychainHelper.delete(account: keychainAccount)
        apiKeyInput = ""
        hasSavedKey = false
        connectionStatus = .idle
        statusMessage = "Chave removida do Keychain."
    }

    func testOpenRouterConnection() {
        let key = activeApiKey
        guard !key.isEmpty else {
            connectionStatus = .error("Sem chave")
            statusMessage = "Cole sua chave sk-or-v1-... do OpenRouter para testar."
            return
        }

        connectionStatus = .testing
        statusMessage = "Conectando ao OpenRouter..."

        Task {
            do {
                let result = try await OpenRouterService.shared.validateApiKey(key)
                self.connectionStatus = .connected(latencyMs: result.latencyMs, modelCount: self.models.count)
                var parts: [String] = ["Conexão real validada (\(result.latencyMs) ms)"]
                if let label = result.label, !label.isEmpty {
                    parts.append("Chave: \(label)")
                }
                if result.isFreeTier {
                    parts.append("Plano gratuito")
                } else if let usage = result.usageUSD {
                    let formatted = String(format: "%.2f", usage).replacingOccurrences(of: ".", with: ",")
                    parts.append("Gasto conta: US$ \(formatted)")
                }
                self.statusMessage = parts.joined(separator: " · ")

                // Also refresh live models silently if still on small default list
                if self.models.count <= MockData.openRouterModels.count {
                    await self.performCatalogRefresh(silent: true)
                }
            } catch {
                self.connectionStatus = .error("Falhou")
                self.statusMessage = error.localizedDescription
            }
        }
    }

    func refreshCatalogFromOpenRouter() {
        Task {
            await performCatalogRefresh(silent: false)
        }
    }

    private func performCatalogRefresh(silent: Bool) async {
        isRefreshingModels = true
        defer { isRefreshingModels = false }

        do {
            let favIds = Set(models.filter { $0.isFavorite }.map { $0.id })
            let liveModels = try await OpenRouterService.shared.fetchModels(
                apiKey: activeApiKey.isEmpty ? nil : activeApiKey,
                favoriteIds: favIds
            )
            if !liveModels.isEmpty {
                self.models = liveModels
                if !self.models.contains(where: { $0.id == self.defaultModelId }), let first = self.models.first {
                    self.defaultModelId = first.id
                }
                self.persistState()
                if !silent {
                    self.statusMessage = "Catálogo atualizado: \(liveModels.count) modelos carregados do OpenRouter."
                }
            }
        } catch {
            if !silent {
                self.statusMessage = "Não foi possível atualizar o catálogo: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Memories & Usage Controls

    func addMemory(title: String, category: String, excerpt: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanExcerpt = excerpt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, !cleanExcerpt.isEmpty else { return }

        let palette: [UInt] = [0x2DBB98, 0x8F62F7, 0xE84435, 0x38BDF8, 0xF0B829]
        let item = MemoryItem(
            id: "mem-\(UUID().uuidString.prefix(6).lowercased())",
            title: cleanTitle,
            category: category.isEmpty ? "Geral" : category,
            excerpt: cleanExcerpt,
            updatedLabel: "Agora",
            accentHex: palette[memories.count % palette.count]
        )
        memories.insert(item, at: 0)
        persistState()
    }

    func deleteMemory(id: String) {
        memories.removeAll(where: { $0.id == id })
        persistState()
    }

    func resetMonthlyUsage() {
        currentMonthlySpendUSD = 0
        inputTokensCount = 0
        outputTokensCount = 0
        dailySpend = AppStore.defaultDailySpend(mockValues: false)
        persistState()
    }

    func markTopicRead(id: String) {
        guard let idx = topics.firstIndex(where: { $0.id == id }) else { return }
        topics[idx].isUnread = false
        persistState()
    }

    // MARK: - Private Helpers

    private func buildPayloadMessages(for agent: Agent) -> [OpenRouterChatPayloadMessage] {
        var systemSections: [String] = []
        if !agent.systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            systemSections.append(agent.systemPrompt)
        } else {
            systemSections.append("Você é \(agent.name), um assistente útil e direto que responde em português do Brasil.")
        }

        if agent.isGroup {
            systemSections.append("Você está coordenando um grupo multi-agente chamado '\(agent.name)'. Responda de forma organizada integrando perspectivas de estratégia, dados e comunicação.")
        }

        if !memories.isEmpty {
            let memSummary = memories.prefix(6).map { "- \($0.title): \($0.excerpt)" }.joined(separator: "\n")
            systemSections.append("Memórias e preferências salvas do usuário:\n\(memSummary)")
        }

        var result: [OpenRouterChatPayloadMessage] = [
            OpenRouterChatPayloadMessage(role: "system", content: systemSections.joined(separator: "\n\n"))
        ]

        // Include last 20 non-error messages for context efficiency
        let recent = agent.messages.filter { !$0.isError }.suffix(20)
        for msg in recent {
            result.append(OpenRouterChatPayloadMessage(
                role: msg.sender == .user ? "user" : "assistant",
                content: msg.text
            ))
        }
        return result
    }

    private func makeReasoningStep(text: String, start: Date, end: Date) -> ReasoningStep? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let seconds = max(1, Int(round(end.timeIntervalSince(start))))
        let paragraphs = trimmed.components(separatedBy: "\n\n").filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let steps = max(1, min(8, paragraphs.count))
        return ReasoningStep(durationSeconds: seconds, stepCount: steps, content: trimmed)
    }

    private func recordUsage(promptTokens: Int, completionTokens: Int, costUSD: Double) {
        inputTokensCount += max(0, promptTokens)
        outputTokensCount += max(0, completionTokens)
        currentMonthlySpendUSD += max(0, costUSD)

        let weekday = Calendar.current.component(.weekday, from: Date())
        // Calendar weekday: 1=Sun, 2=Mon, ... 7=Sat -> map to Mon(0)...Sun(6)
        let mappedIndex = (weekday + 5) % 7
        if mappedIndex < dailySpend.count {
            dailySpend[mappedIndex].amountUSD += max(0, costUSD)
        }
    }

    private func formatTokens(_ count: Int) -> String {
        if count >= 1_000_000 {
            let m = Double(count) / 1_000_000.0
            return String(format: "%.2fM", m).replacingOccurrences(of: ".", with: ",")
        } else if count >= 1_000 {
            let k = Double(count) / 1_000.0
            return String(format: "%.1fK", k).replacingOccurrences(of: ".", with: ",")
        }
        return "\(count)"
    }

    private func formattedCurrentTime() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = "'Hoje' HH:mm"
        return formatter.string(from: Date())
    }
}
