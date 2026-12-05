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
    case agentInfo(agentId: String)
    case createChannel
    case settings(initialTab: SettingsFocusSection = .overview)
    case topics
    case routines
    case workflows
    case marketplace
    case usage
    case library
    case hiddenChats
    case sideQuestion(agentId: String, quotedMessage: String)

    var id: String {
        switch self {
        case .createAgent: return "createAgent"
        case .editAgent(let agent): return "editAgent-\(agent.id)"
        case .agentInfo(let id): return "agentInfo-\(id)"
        case .createChannel: return "createChannel"
        case .settings(let section): return "settings-\(section.rawValue)"
        case .topics: return "topics"
        case .routines: return "routines"
        case .workflows: return "workflows"
        case .marketplace: return "marketplace"
        case .usage: return "usage"
        case .library: return "library"
        case .hiddenChats: return "hiddenChats"
        case .sideQuestion(let id, _): return "sideQuestion-\(id)"
        }
    }
}

enum SettingsFocusSection: String {
    case overview
    case models
    case spending
}

struct WorkflowExecutionProgress: Equatable {
    let workflowId: String
    var currentStepIndex: Int
    var totalSteps: Int
    var stepOutputs: [String]
    var isRunning: Bool
    var errorMessage: String?
}

@MainActor
final class AppStore: ObservableObject {
    @Published var agents: [Agent] = MockData.initialAgents
    @Published var models: [OpenRouterModel] = MockData.openRouterModels
    @Published var topics: [TopicItem] = MockData.topics
    @Published var memories: [MemoryItem] = MockData.memories
    @Published var routines: [RoutineItem] = MockData.routines
    @Published var workflows: [WorkflowItem] = MockData.workflows

    @Published var defaultModelId: String = "deepseek/deepseek-r1"
    @Published var apiKeyInput: String = ""
    @Published var hasSavedKey: Bool = false
    @Published var connectionStatus: ConnectionStatus = .idle
    @Published var statusMessage: String? = "Cole sua chave sk-or-v1-... para ativar respostas reais do OpenRouter."
    @Published var isRefreshingModels: Bool = false

    // Spending controls (OpenRouter-only local tracking, zero AI subscriptions)
    @Published var currentMonthlySpendUSD: Double = 0.0
    @Published var monthlyLimitEnabled: Bool = true
    @Published var monthlyLimitUSD: Double = 20.00
    @Published var inputTokensCount: Int = 0
    @Published var outputTokensCount: Int = 0
    @Published var dailySpend: [DailySpendEntry] = AppStore.defaultDailySpend(mockValues: false)

    // Navigation & Live state
    @Published var isSidebarOpen: Bool = false
    @Published var activeSheet: ActiveSheet?
    @Published var pendingOpenAgentId: String?
    @Published var pendingDraftForAgent: (agentId: String, text: String)?
    @Published var searchQuery: String = ""
    @Published var selectedFilter: AgentFilter = .all
    @Published var streamingAgentIds: Set<String> = []
    @Published var runningRoutineIds: Set<String> = []
    @Published var workflowProgress: WorkflowExecutionProgress?

    let isUITesting: Bool
    private let keychainAccount = "openrouter_api_key"
    private var activeStreamTasks: [String: Task<Void, Never>] = [:]

    enum AgentFilter: String, CaseIterable {
        case all = "Agentes"
        case groups = "Canais"
        case solo = "Individuais"
        case unread = "Não lidos"
    }

    init() {
        let uiTesting = ProcessInfo.processInfo.arguments.contains("-UITesting")
        self.isUITesting = uiTesting

        if uiTesting {
            self.currentMonthlySpendUSD = 2.57
            self.inputTokensCount = 1_420_000
            self.outputTokensCount = 385_000
            self.dailySpend = AppStore.defaultDailySpend(mockValues: true)
            self.connectionStatus = .connected(latencyMs: 142, modelCount: MockData.openRouterModels.count)
            self.statusMessage = "OpenRouter conectado · \(MockData.openRouterModels.count) modelos prontos."
            return
        }

        if let savedState = LocalPersistence.load() {
            self.agents = savedState.agents.map { agent in
                var clean = agent
                clean.isShowingThinkingIndicator = false
                return clean
            }
            if !savedState.models.isEmpty { self.models = savedState.models }
            self.topics = savedState.topics
            self.memories = savedState.memories
            self.routines = savedState.routines
            self.workflows = savedState.workflows
            self.defaultModelId = savedState.defaultModelId
            self.currentMonthlySpendUSD = savedState.currentMonthlySpendUSD
            self.monthlyLimitEnabled = savedState.monthlyLimitEnabled
            self.monthlyLimitUSD = savedState.monthlyLimitUSD
            self.inputTokensCount = savedState.inputTokensCount
            self.outputTokensCount = savedState.outputTokensCount
            if !savedState.dailySpend.isEmpty { self.dailySpend = savedState.dailySpend }
        } else {
            self.agents = MockData.initialAgents.map { agent in
                var clean = agent
                clean.isShowingThinkingIndicator = false
                return clean
            }
            self.dailySpend = AppStore.defaultDailySpend(mockValues: false)
        }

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

    var visibleAgents: [Agent] {
        agents.filter { !$0.isHidden }
    }

    var hiddenAgents: [Agent] {
        agents.filter { $0.isHidden }
    }

    var pinnedAgents: [Agent] {
        visibleAgents.filter { $0.isPinned }
    }

    var filteredAgents: [Agent] {
        let nonPinnedOrAll = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? visibleAgents.filter { !$0.isPinned }
            : visibleAgents

        let base: [Agent]
        switch selectedFilter {
        case .all:
            base = nonPinnedOrAll
        case .groups:
            base = nonPinnedOrAll.filter { $0.isGroup }
        case .solo:
            base = nonPinnedOrAll.filter { !$0.isGroup }
        case .unread:
            base = nonPinnedOrAll.filter { $0.unreadCount > 0 }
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

    var nextRoutineSummary: String? {
        routines.first(where: { $0.isEnabled })?.scheduleSummary
    }

    var activeFavoriteModels: [OpenRouterModel] {
        models.filter { $0.isFavorite }
    }

    var formattedSpendBRLStyle: String {
        formatUSD(currentMonthlySpendUSD)
    }

    var formattedLimitBRLStyle: String {
        formatUSD(monthlyLimitUSD)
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

    var activeApiKey: String {
        let saved = KeychainHelper.load(account: keychainAccount) ?? ""
        if !saved.isEmpty { return saved }
        return apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func isAgentBusy(_ agentId: String) -> Bool {
        streamingAgentIds.contains(agentId) || (agent(for: agentId)?.isShowingThinkingIndicator ?? false)
    }

    func model(for id: String) -> OpenRouterModel {
        models.first(where: { $0.id == id }) ?? models[0]
    }

    func agent(for id: String) -> Agent? {
        agents.first(where: { $0.id == id })
    }

    func formatUSD(_ value: Double) -> String {
        let formatted = String(format: "%.2f", value).replacingOccurrences(of: ".", with: ",")
        return "US$ \(formatted)"
    }

    // MARK: - Persistence

    func persistState() {
        guard !isUITesting else { return }
        let snapshot = PersistedAppState(
            agents: agents,
            models: models,
            topics: topics,
            memories: memories,
            routines: routines,
            workflows: workflows,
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

    // MARK: - Agents & Channels CRUD

    func saveAgent(
        existingId: String?,
        name: String,
        avatar: AvatarSpec,
        systemPrompt: String,
        modelId: String,
        backupModelId: String? = nil,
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
            agents[index].backupModelId = backupModelId
            agents[index].temperature = temperature
            agents[index].subtitle = agents[index].isGroup ? agents[index].subtitle : subtitle
        } else {
            let newAgent = Agent(
                id: "agent-\(UUID().uuidString.prefix(8).lowercased())",
                name: finalName,
                subtitle: subtitle,
                avatar: avatar,
                systemPrompt: systemPrompt.isEmpty
                    ? "Ajude o usuário de forma clara, prática e direta em português do Brasil."
                    : systemPrompt,
                modelId: modelId,
                backupModelId: backupModelId,
                temperature: temperature,
                lastMessagePreview: "Pronto para conversar com \(selectedModel.name)!",
                lastDateLabel: "Agora"
            )
            agents.insert(newAgent, at: min(1, agents.count))
        }
        persistState()
    }

    func createChannel(name: String, memberIds: [String], instructions: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "Novo Canal" : trimmed
        let members = memberIds.compactMap { agent(for: $0) }
        guard !members.isEmpty else { return }

        let avatars = Array(members.prefix(4).map(\.avatar))
        let primary = members[0]
        let channel = Agent(
            id: "canal-\(UUID().uuidString.prefix(8).lowercased())",
            name: finalName,
            subtitle: "Canal · \(members.count) agentes",
            avatar: primary.avatar,
            groupAvatars: avatars,
            memberAgentIds: members.map(\.id),
            systemPrompt: instructions.isEmpty
                ? "Canal multi-agente reunindo \(members.map(\.name).joined(separator: ", ")). Cada agente contribui de acordo com sua especialidade em português do Brasil."
                : instructions,
            modelId: defaultModelId,
            backupModelId: "meta-llama/llama-3.3-70b-instruct",
            temperature: 0.7,
            lastMessagePreview: "Canal criado com \(members.map(\.name).joined(separator: ", "))",
            lastDateLabel: "Agora"
        )
        agents.insert(channel, at: 0)
        persistState()
        pendingOpenAgentId = channel.id
    }

    func togglePinAgent(_ agentId: String) {
        guard let idx = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[idx].isPinned.toggle()
        persistState()
    }

    func setAgentHidden(_ agentId: String, hidden: Bool) {
        guard let idx = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[idx].isHidden = hidden
        if hidden { agents[idx].isPinned = false }
        persistState()
    }

    func toggleTintedBackdrop(for agentId: String) {
        guard let idx = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[idx].useTintedBackdrop.toggle()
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

    func changeAgentBackupModel(agentId: String, modelId: String?) {
        guard let index = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[index].backupModelId = modelId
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

    func togglePinMessage(agentId: String, messageId: UUID) {
        guard let aIdx = agents.firstIndex(where: { $0.id == agentId }),
              let mIdx = agents[aIdx].messages.firstIndex(where: { $0.id == messageId }) else { return }
        agents[aIdx].messages[mIdx].isPinned.toggle()
        persistState()
    }

    func deleteMessage(agentId: String, messageId: UUID) {
        guard let aIdx = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[aIdx].messages.removeAll(where: { $0.id == messageId })
        persistState()
    }

    // MARK: - Marketplace Installation (OpenBot Loja)

    func installMarketplaceAgent(_ item: MarketplaceItem) -> Agent {
        if let existing = agents.first(where: { $0.id == "mkt-\(item.slug)" }) {
            pendingOpenAgentId = existing.id
            return existing
        }
        let modelId = models.contains(where: { $0.id == item.recommendedModelId })
            ? item.recommendedModelId
            : defaultModelId
        let selectedModel = model(for: modelId)
        let avatar = item.avatarPreview ?? AvatarSpec(style: .plush, shape: .squircle, eyes: .happy, color: .mintTeal)
        let agent = Agent(
            id: "mkt-\(item.slug)",
            name: item.name,
            subtitle: "Chat principal · \(selectedModel.name)",
            avatar: avatar,
            systemPrompt: item.instructions,
            modelId: modelId,
            backupModelId: "meta-llama/llama-3.3-70b-instruct",
            temperature: 0.65,
            lastMessagePreview: item.tagline,
            lastDateLabel: "Novo"
        )
        agents.insert(agent, at: min(1, agents.count))
        persistState()
        return agent
    }

    func toggleSkill(_ slug: String, on agentId: String) {
        guard let idx = agents.firstIndex(where: { $0.id == agentId }) else { return }
        if agents[idx].installedSkillSlugs.contains(slug) {
            agents[idx].installedSkillSlugs.removeAll(where: { $0 == slug })
        } else {
            agents[idx].installedSkillSlugs.append(slug)
        }
        persistState()
    }

    func tryPromptInChat(agentId: String, prompt: String) {
        pendingDraftForAgent = (agentId: agentId, text: prompt)
        pendingOpenAgentId = agentId
    }

    // MARK: - Real OpenRouter Streaming Chat (with Backup Model Fallback & Channel Orchestration)

    func sendMessage(text: String, to agentId: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = agents.firstIndex(where: { $0.id == agentId }) else {
            return
        }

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
                text: "Para receber respostas reais de IA, cole sua chave do OpenRouter (`sk-or-v1-...`) na tela de Configurações.",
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
        streamingAgentIds.insert(agentId)
        persistState()

        let task = Task { [weak self] in
            guard let self else { return }
            defer {
                self.activeStreamTasks[agentId] = nil
                self.streamingAgentIds.remove(agentId)
                if let idx = self.agents.firstIndex(where: { $0.id == agentId }) {
                    self.agents[idx].isShowingThinkingIndicator = false
                }
            }

            if currentAgent.isGroup {
                let speakers = self.resolveChannelSpeakers(for: currentAgent, userMessage: trimmed)
                for speaker in speakers {
                    if Task.isCancelled { break }
                    await self.runSingleAssistantTurn(
                        chatAgentId: agentId,
                        speakerAgent: speaker,
                        channelContext: currentAgent,
                        apiKey: apiKey
                    )
                }
            } else {
                await self.runSingleAssistantTurn(
                    chatAgentId: agentId,
                    speakerAgent: currentAgent,
                    channelContext: nil,
                    apiKey: apiKey
                )
            }
        }

        activeStreamTasks[agentId] = task
    }

    private func resolveChannelSpeakers(for channel: Agent, userMessage: String) -> [Agent] {
        let members = channel.memberAgentIds.compactMap { agent(for: $0) }
        guard !members.isEmpty else { return [channel] }

        // Check explicit @mentions first
        let mentioned = members.filter {
            userMessage.localizedCaseInsensitiveContains("@\($0.name)")
        }
        if !mentioned.isEmpty {
            return mentioned
        }

        // Otherwise coordinate up to 2 specialists cleanly
        return Array(members.prefix(2))
    }

    private func runSingleAssistantTurn(
        chatAgentId: String,
        speakerAgent: Agent,
        channelContext: Agent?,
        apiKey: String
    ) async {
        guard let chatIdx = agents.firstIndex(where: { $0.id == chatAgentId }) else { return }
        let primaryModelId = speakerAgent.modelId
        let backupModelId = speakerAgent.backupModelId ?? channelContext?.backupModelId
        let candidateModels: [String] = {
            if let backup = backupModelId, !backup.isEmpty, backup != primaryModelId {
                return [primaryModelId, backup]
            }
            return [primaryModelId]
        }()

        let payloadMessages = buildPayloadMessages(
            chatAgent: agents[chatIdx],
            speakerAgent: speakerAgent,
            channelContext: channelContext
        )

        var lastError: Error?
        for (attemptIdx, modelId) in candidateModels.enumerated() {
            if Task.isCancelled { return }
            let selectedModel = model(for: modelId)
            if let idx = agents.firstIndex(where: { $0.id == chatAgentId }) {
                agents[idx].isShowingThinkingIndicator = true
                let prefix = attemptIdx > 0 ? "Alternando para modelo reserva (\(selectedModel.name))..." : "Conectando \(speakerAgent.name) via \(selectedModel.name)..."
                agents[idx].liveThinkingPreview = prefix
            }

            let assistantMessageId = UUID()
            let startTime = Date()
            var reasoningBuffer = ""
            var contentBuffer = ""
            var hasInsertedBubble = false
            var thinkingEndTime: Date?
            var finalUsage: OpenRouterUsageSnapshot?

            do {
                let stream = OpenRouterService.shared.streamChatCompletion(
                    apiKey: apiKey,
                    modelId: modelId,
                    messages: payloadMessages,
                    temperature: speakerAgent.temperature
                )

                for try await event in stream {
                    if Task.isCancelled { break }
                    switch event {
                    case .reasoningDelta(let chunk):
                        reasoningBuffer += chunk
                        if let idx = agents.firstIndex(where: { $0.id == chatAgentId }) {
                            agents[idx].liveThinkingPreview = reasoningBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
                        }

                    case .contentDelta(let chunk):
                        if thinkingEndTime == nil { thinkingEndTime = Date() }
                        contentBuffer += chunk
                        guard let idx = agents.firstIndex(where: { $0.id == chatAgentId }) else { continue }
                        let reasoningStep = makeReasoningStep(text: reasoningBuffer, start: startTime, end: thinkingEndTime ?? Date())

                        if !hasInsertedBubble {
                            hasInsertedBubble = true
                            agents[idx].isShowingThinkingIndicator = false
                            let newMsg = ChatMessage(
                                id: assistantMessageId,
                                sender: .assistant,
                                text: contentBuffer,
                                reasoning: reasoningStep,
                                speakerName: channelContext != nil ? speakerAgent.name : nil
                            )
                            agents[idx].messages.append(newMsg)
                        } else if let mIdx = agents[idx].messages.firstIndex(where: { $0.id == assistantMessageId }) {
                            agents[idx].messages[mIdx].text = contentBuffer
                            if let step = reasoningStep {
                                agents[idx].messages[mIdx].reasoning = step
                            }
                        }

                    case .usage(let usage):
                        finalUsage = usage
                    }
                }

                if let idx = agents.firstIndex(where: { $0.id == chatAgentId }) {
                    agents[idx].isShowingThinkingIndicator = false
                    let cleanedContent = contentBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
                    let reasoningStep = makeReasoningStep(text: reasoningBuffer, start: startTime, end: thinkingEndTime ?? Date())

                    if !cleanedContent.isEmpty {
                        if !hasInsertedBubble {
                            agents[idx].messages.append(ChatMessage(
                                id: assistantMessageId,
                                sender: .assistant,
                                text: cleanedContent,
                                reasoning: reasoningStep,
                                speakerName: channelContext != nil ? speakerAgent.name : nil
                            ))
                        } else if let mIdx = agents[idx].messages.firstIndex(where: { $0.id == assistantMessageId }) {
                            agents[idx].messages[mIdx].text = cleanedContent
                            if let step = reasoningStep {
                                agents[idx].messages[mIdx].reasoning = step
                            }
                        }
                        agents[idx].lastMessagePreview = cleanedContent
                        agents[idx].lastDateLabel = "Agora"
                    }

                    let promptTokens = finalUsage?.promptTokens ?? max(1, payloadMessages.reduce(0) { $0 + $1.content.count } / 4)
                    let completionTokens = finalUsage?.completionTokens ?? max(1, (cleanedContent.count + reasoningBuffer.count) / 4)
                    let cost = finalUsage?.costUSD ?? selectedModel.estimatedCostUSD(
                        promptTokens: promptTokens,
                        completionTokens: completionTokens
                    )
                    recordUsage(
                        agentId: chatAgentId,
                        promptTokens: promptTokens,
                        completionTokens: completionTokens,
                        costUSD: cost
                    )
                    connectionStatus = .connected(
                        latencyMs: max(40, Int((thinkingEndTime ?? Date()).timeIntervalSince(startTime) * 1000)),
                        modelCount: models.count
                    )
                    persistState()
                }
                return // Success!
            } catch {
                lastError = error
                // Only fallback if no partial content was streamed yet and there's another backup model
                if hasInsertedBubble || attemptIdx == candidateModels.count - 1 {
                    break
                }
            }
        }

        if !Task.isCancelled, let error = lastError, let idx = agents.firstIndex(where: { $0.id == chatAgentId }) {
            agents[idx].isShowingThinkingIndicator = false
            agents[idx].messages.append(ChatMessage(
                sender: .assistant,
                text: error.localizedDescription,
                speakerName: channelContext != nil ? speakerAgent.name : nil,
                isError: true
            ))
            agents[idx].lastMessagePreview = "Erro ao responder"
            if case OpenRouterError.invalidApiKey = error {
                connectionStatus = .error("Chave inválida")
            }
            persistState()
        }
    }

    func stopThinking(for agentId: String) {
        activeStreamTasks[agentId]?.cancel()
        activeStreamTasks[agentId] = nil
        streamingAgentIds.remove(agentId)
        guard let index = agents.firstIndex(where: { $0.id == agentId }) else { return }
        agents[index].isShowingThinkingIndicator = false
        persistState()
    }

    // MARK: - Routines (Agenda)

    func addRoutine(title: String, agentId: String, scheduleSummary: String, prompt: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, !cleanPrompt.isEmpty else { return }
        let routine = RoutineItem(
            id: "routine-\(UUID().uuidString.prefix(6).lowercased())",
            title: cleanTitle,
            agentId: agentId,
            scheduleSummary: scheduleSummary.isEmpty ? "diário às 09:00" : scheduleSummary,
            prompt: cleanPrompt,
            isEnabled: true,
            lastRunLabel: nil
        )
        routines.insert(routine, at: 0)
        persistState()
    }

    func toggleRoutine(id: String) {
        guard let idx = routines.firstIndex(where: { $0.id == id }) else { return }
        routines[idx].isEnabled.toggle()
        persistState()
    }

    func deleteRoutine(id: String) {
        routines.removeAll(where: { $0.id == id })
        persistState()
    }

    func runRoutineNow(_ routine: RoutineItem) {
        guard let idx = routines.firstIndex(where: { $0.id == routine.id }) else { return }
        routines[idx].lastRunLabel = "Executada agora"
        persistState()
        sendMessage(text: "[Rotina: \(routine.title)]\n\(routine.prompt)", to: routine.agentId)
        pendingOpenAgentId = routine.agentId
        activeSheet = nil
    }

    // MARK: - Workflows (Fluxos de Trabalho Multi-Etapas no OpenRouter)

    func addWorkflow(name: String, description: String, steps: [WorkflowStepItem]) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, !steps.isEmpty else { return }
        let wf = WorkflowItem(
            id: "wf-\(UUID().uuidString.prefix(6).lowercased())",
            name: cleanName,
            description: description.isEmpty ? "Fluxo automatizado de \(steps.count) etapas." : description,
            triggerSummary: "Manual · \(steps.count) etapas",
            steps: steps,
            lastRunSummary: nil,
            lastRunDateLabel: nil
        )
        workflows.insert(wf, at: 0)
        persistState()
    }

    func deleteWorkflow(id: String) {
        workflows.removeAll(where: { $0.id == id })
        persistState()
    }

    func runWorkflow(_ workflow: WorkflowItem, initialInput: String) {
        let key = activeApiKey
        guard !key.isEmpty else {
            workflowProgress = WorkflowExecutionProgress(
                workflowId: workflow.id,
                currentStepIndex: 0,
                totalSteps: workflow.steps.count,
                stepOutputs: [],
                isRunning: false,
                errorMessage: OpenRouterError.missingApiKey.localizedDescription
            )
            return
        }

        let input = initialInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let seedText = input.isEmpty ? "Tema geral de demonstração" : input

        workflowProgress = WorkflowExecutionProgress(
            workflowId: workflow.id,
            currentStepIndex: 0,
            totalSteps: workflow.steps.count,
            stepOutputs: Array(repeating: "", count: workflow.steps.count),
            isRunning: true,
            errorMessage: nil
        )

        Task {
            var previousOutput = seedText
            for (stepIndex, step) in workflow.steps.enumerated() {
                self.workflowProgress?.currentStepIndex = stepIndex
                let stepAgent = self.agent(for: step.agentId) ?? self.agents[0]
                let stepModel = self.model(for: stepAgent.modelId)

                let messages = [
                    OpenRouterChatPayloadMessage(
                        role: "system",
                        content: "\(stepAgent.systemPrompt)\n\nVocê está executando a etapa \(stepIndex + 1) do fluxo '\(workflow.name)'. Responda em português do Brasil de forma clara e estruturada."
                    ),
                    OpenRouterChatPayloadMessage(
                        role: "user",
                        content: "Instrução desta etapa: \(step.instruction)\n\nEntrada recebida:\n\(previousOutput)"
                    )
                ]

                var collected = ""
                var usageSnap: OpenRouterUsageSnapshot?
                do {
                    let stream = OpenRouterService.shared.streamChatCompletion(
                        apiKey: key,
                        modelId: stepAgent.modelId,
                        messages: messages,
                        temperature: stepAgent.temperature
                    )
                    for try await event in stream {
                        switch event {
                        case .contentDelta(let chunk):
                            collected += chunk
                            if self.workflowProgress?.stepOutputs.indices.contains(stepIndex) == true {
                                self.workflowProgress?.stepOutputs[stepIndex] = collected
                            }
                        case .usage(let u):
                            usageSnap = u
                        case .reasoningDelta:
                            break
                        }
                    }

                    let promptTokens = usageSnap?.promptTokens ?? max(1, (step.instruction.count + previousOutput.count) / 4)
                    let compTokens = usageSnap?.completionTokens ?? max(1, collected.count / 4)
                    let cost = usageSnap?.costUSD ?? stepModel.estimatedCostUSD(promptTokens: promptTokens, completionTokens: compTokens)
                    self.recordUsage(agentId: stepAgent.id, promptTokens: promptTokens, completionTokens: compTokens, costUSD: cost)
                    previousOutput = collected
                } catch {
                    self.workflowProgress?.isRunning = false
                    self.workflowProgress?.errorMessage = "Etapa \(stepIndex + 1) falhou: \(error.localizedDescription)"
                    return
                }
            }

            self.workflowProgress?.isRunning = false
            if let wfIdx = self.workflows.firstIndex(where: { $0.id == workflow.id }) {
                self.workflows[wfIdx].lastRunSummary = String(previousOutput.prefix(160))
                self.workflows[wfIdx].lastRunDateLabel = "Agora"
            }
            self.persistState()
        }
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
                    parts.append("Gasto conta: \(self.formatUSD(usage))")
                }
                self.statusMessage = parts.joined(separator: " · ")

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

    // MARK: - Topics, Memories & Usage

    func addTopic(title: String, agentId: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let ag = agent(for: agentId) else { return }
        let topic = TopicItem(
            id: "topic-\(UUID().uuidString.prefix(6).lowercased())",
            title: clean,
            agentId: ag.id,
            agentName: ag.name,
            avatar: ag.avatar,
            preview: "Novo tópico iniciado",
            timeLabel: "Agora",
            isUnread: false,
            isCompleted: false
        )
        topics.insert(topic, at: 0)
        persistState()
    }

    func toggleTopicCompleted(id: String) {
        guard let idx = topics.firstIndex(where: { $0.id == id }) else { return }
        topics[idx].isCompleted.toggle()
        topics[idx].isUnread = false
        persistState()
    }

    func markTopicRead(id: String) {
        guard let idx = topics.firstIndex(where: { $0.id == id }) else { return }
        topics[idx].isUnread = false
        persistState()
    }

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
        for i in agents.indices {
            agents[i].totalSpendUSD = 0
            agents[i].totalTokens = 0
        }
        persistState()
    }

    // MARK: - Private Helpers

    private func buildPayloadMessages(
        chatAgent: Agent,
        speakerAgent: Agent,
        channelContext: Agent?
    ) -> [OpenRouterChatPayloadMessage] {
        var systemSections: [String] = []
        if !speakerAgent.systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            systemSections.append(speakerAgent.systemPrompt)
        } else {
            systemSections.append("Você é \(speakerAgent.name), um assistente útil e direto que responde em português do Brasil.")
        }

        if let channel = channelContext {
            systemSections.append("Você está participando do canal multi-agente '\(channel.name)'. Objetivo do canal: \(channel.systemPrompt). Contribua especificamente na sua especialidade como \(speakerAgent.name) de forma concisa sem repetir o que outro agente já disse.")
        }

        let activeSkillSlugs = Set(speakerAgent.installedSkillSlugs + (channelContext?.installedSkillSlugs ?? []))
        let skillsText = activeSkillSlugs.compactMap { MarketplaceCatalog.skill(for: $0)?.instructions }
        if !skillsText.isEmpty {
            systemSections.append("Skills ativas neste agente:\n" + skillsText.joined(separator: "\n"))
        }

        if !memories.isEmpty {
            let memSummary = memories.prefix(6).map { "- \($0.title): \($0.excerpt)" }.joined(separator: "\n")
            systemSections.append("Memórias e preferências salvas do usuário:\n\(memSummary)")
        }

        var result: [OpenRouterChatPayloadMessage] = [
            OpenRouterChatPayloadMessage(role: "system", content: systemSections.joined(separator: "\n\n"))
        ]

        let recent = chatAgent.messages.filter { !$0.isError }.suffix(20)
        for msg in recent {
            let prefix = (channelContext != nil && msg.sender == .assistant && msg.speakerName != nil)
                ? "[\(msg.speakerName!)]: "
                : ""
            result.append(OpenRouterChatPayloadMessage(
                role: msg.sender == .user ? "user" : "assistant",
                content: prefix + msg.text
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

    private func recordUsage(agentId: String, promptTokens: Int, completionTokens: Int, costUSD: Double) {
        let p = max(0, promptTokens)
        let c = max(0, completionTokens)
        let cost = max(0, costUSD)

        inputTokensCount += p
        outputTokensCount += c
        currentMonthlySpendUSD += cost

        if let idx = agents.firstIndex(where: { $0.id == agentId }) {
            agents[idx].totalTokens += (p + c)
            agents[idx].totalSpendUSD += cost
        }

        let weekday = Calendar.current.component(.weekday, from: Date())
        let mappedIndex = (weekday + 5) % 7
        if mappedIndex < dailySpend.count {
            dailySpend[mappedIndex].amountUSD += cost
        }
    }

    func formatTokens(_ count: Int) -> String {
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
