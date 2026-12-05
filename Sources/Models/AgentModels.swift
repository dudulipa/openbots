import Foundation

struct ReasoningStep: Identifiable, Codable, Hashable {
    let id: UUID
    let durationSeconds: Int
    let stepCount: Int
    let content: String

    init(
        id: UUID = UUID(),
        durationSeconds: Int,
        stepCount: Int = 1,
        content: String
    ) {
        self.id = id
        self.durationSeconds = durationSeconds
        self.stepCount = stepCount
        self.content = content
    }

    var summaryLabel: String {
        let stepWord = stepCount == 1 ? "etapa" : "etapas"
        return "Pensou por \(durationSeconds) s · \(stepCount) \(stepWord)"
    }
}

enum MessageSender: String, Codable, Hashable {
    case user
    case assistant
}

struct ChatMessage: Identifiable, Codable, Hashable {
    let id: UUID
    let sender: MessageSender
    var text: String
    let timestampLabel: String?
    var reasoning: ReasoningStep?
    let speakerName: String?
    var isError: Bool
    var isPinned: Bool

    init(
        id: UUID = UUID(),
        sender: MessageSender,
        text: String,
        timestampLabel: String? = nil,
        reasoning: ReasoningStep? = nil,
        speakerName: String? = nil,
        isError: Bool = false,
        isPinned: Bool = false
    ) {
        self.id = id
        self.sender = sender
        self.text = text
        self.timestampLabel = timestampLabel
        self.reasoning = reasoning
        self.speakerName = speakerName
        self.isError = isError
        self.isPinned = isPinned
    }
}

struct Agent: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var subtitle: String
    var avatar: AvatarSpec
    var groupAvatars: [AvatarSpec]?
    var memberAgentIds: [String]
    var systemPrompt: String
    var modelId: String
    var backupModelId: String?
    var temperature: Double
    var lastMessagePreview: String
    var lastDateLabel: String
    var unreadCount: Int
    var messages: [ChatMessage]
    var isShowingThinkingIndicator: Bool
    var liveThinkingPreview: String
    var isPinned: Bool
    var isHidden: Bool
    var useTintedBackdrop: Bool
    var installedSkillSlugs: [String]
    var totalSpendUSD: Double
    var totalTokens: Int

    var isGroup: Bool {
        if !memberAgentIds.isEmpty { return true }
        guard let members = groupAvatars else { return false }
        return !members.isEmpty
    }

    init(
        id: String,
        name: String,
        subtitle: String,
        avatar: AvatarSpec,
        groupAvatars: [AvatarSpec]? = nil,
        memberAgentIds: [String] = [],
        systemPrompt: String,
        modelId: String,
        backupModelId: String? = nil,
        temperature: Double = 0.7,
        lastMessagePreview: String,
        lastDateLabel: String,
        unreadCount: Int = 0,
        messages: [ChatMessage] = [],
        isShowingThinkingIndicator: Bool = false,
        liveThinkingPreview: String = "Pensando...",
        isPinned: Bool = false,
        isHidden: Bool = false,
        useTintedBackdrop: Bool = false,
        installedSkillSlugs: [String] = [],
        totalSpendUSD: Double = 0,
        totalTokens: Int = 0
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.avatar = avatar
        self.groupAvatars = groupAvatars
        self.memberAgentIds = memberAgentIds
        self.systemPrompt = systemPrompt
        self.modelId = modelId
        self.backupModelId = backupModelId
        self.temperature = temperature
        self.lastMessagePreview = lastMessagePreview
        self.lastDateLabel = lastDateLabel
        self.unreadCount = unreadCount
        self.messages = messages
        self.isShowingThinkingIndicator = isShowingThinkingIndicator
        self.liveThinkingPreview = liveThinkingPreview
        self.isPinned = isPinned
        self.isHidden = isHidden
        self.useTintedBackdrop = useTintedBackdrop
        self.installedSkillSlugs = installedSkillSlugs
        self.totalSpendUSD = totalSpendUSD
        self.totalTokens = totalTokens
    }
}

struct TopicItem: Identifiable, Codable, Hashable {
    let id: String
    var title: String
    var agentId: String
    var agentName: String
    var avatar: AvatarSpec
    var preview: String
    var timeLabel: String
    var isUnread: Bool
    var isCompleted: Bool
}

struct MemoryItem: Identifiable, Codable, Hashable {
    let id: String
    var title: String
    var category: String
    var excerpt: String
    var updatedLabel: String
    var accentHex: UInt
}

struct DailySpendEntry: Identifiable, Codable, Hashable {
    let id: String
    let dayLabel: String
    var amountUSD: Double
}

// MARK: - OpenBot Routines (Agenda)

struct RoutineItem: Identifiable, Codable, Hashable {
    let id: String
    var title: String
    var agentId: String
    var scheduleSummary: String
    var prompt: String
    var isEnabled: Bool
    var lastRunLabel: String?
}

// MARK: - OpenBot Workflows (Fluxos de Trabalho)

struct WorkflowStepItem: Identifiable, Codable, Hashable {
    let id: String
    var title: String
    var agentId: String
    var instruction: String
}

struct WorkflowItem: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var description: String
    var triggerSummary: String
    var steps: [WorkflowStepItem]
    var lastRunSummary: String?
    var lastRunDateLabel: String?
}

// MARK: - OpenBot Marketplace (Loja de Skills & Agentes)

enum MarketplaceKind: String, CaseIterable, Identifiable, Codable, Hashable {
    case skill = "Skill"
    case agent = "Agente"

    var id: String { rawValue }
}

enum MarketplaceCategory: String, CaseIterable, Identifiable, Codable, Hashable {
    case productivity = "Produtividade"
    case research = "Pesquisa"
    case documents = "Escrita"
    case coding = "Código"
    case analytics = "Dados"
    case design = "Design"

    var id: String { rawValue }
}

struct MarketplaceItem: Identifiable, Codable, Hashable {
    let id: String
    let slug: String
    let kind: MarketplaceKind
    let category: MarketplaceCategory
    let name: String
    let tagline: String
    let creator: String
    let iconSymbol: String
    let accentHex: UInt
    let avatarPreview: AvatarSpec?
    let featured: Bool
    let instructions: String
    let examplePrompt: String
    let recommendedModelId: String
}
