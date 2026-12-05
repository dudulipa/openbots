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
    let text: String
    let timestampLabel: String?
    let reasoning: ReasoningStep?
    let speakerName: String?

    init(
        id: UUID = UUID(),
        sender: MessageSender,
        text: String,
        timestampLabel: String? = nil,
        reasoning: ReasoningStep? = nil,
        speakerName: String? = nil
    ) {
        self.id = id
        self.sender = sender
        self.text = text
        self.timestampLabel = timestampLabel
        self.reasoning = reasoning
        self.speakerName = speakerName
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

struct TopicItem: Identifiable, Hashable {
    let id: String
    let title: String
    let agentName: String
    let avatar: AvatarSpec
    let preview: String
    let timeLabel: String
    let isUnread: Bool
}

struct MemoryItem: Identifiable, Hashable {
    let id: String
    let title: String
    let category: String
    let excerpt: String
    let updatedLabel: String
    let accentHex: UInt
}
