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
    var isError: Bool = false

    init(
        id: UUID = UUID(),
        sender: MessageSender,
        text: String,
        timestampLabel: String? = nil,
        reasoning: ReasoningStep? = nil,
        speakerName: String? = nil,
        isError: Bool = false
    ) {
        self.id = id
        self.sender = sender
        self.text = text
        self.timestampLabel = timestampLabel
        self.reasoning = reasoning
        self.speakerName = speakerName
        self.isError = isError
    }
}

struct Agent: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var subtitle: String
    var avatar: AvatarSpec
    var groupAvatars: [AvatarSpec]?
    var systemPrompt: String
    var modelId: String
    var temperature: Double
    var lastMessagePreview: String
    var lastDateLabel: String
    var unreadCount: Int
    var messages: [ChatMessage]
    var isShowingThinkingIndicator: Bool
    var liveThinkingPreview: String

    var isGroup: Bool {
        guard let members = groupAvatars else { return false }
        return !members.isEmpty
    }
}

struct TopicItem: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let agentName: String
    let avatar: AvatarSpec
    let preview: String
    let timeLabel: String
    var isUnread: Bool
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
