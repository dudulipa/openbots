import SwiftUI

/// Ported from OpenBot's `side-question`: ask a quick parallel follow-up about a specific message
/// without cluttering the main conversation, powered live by OpenRouter.
struct SideQuestionSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let agentId: String
    let quotedMessage: String

    @State private var question: String = ""
    @State private var answer: String = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var agent: Agent {
        store.agent(for: agentId) ?? store.agents[0]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Mensagem de referência", systemImage: "quote.opening")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(agent.avatar.color.color)
                            Text(quotedMessage)
                                .font(.system(size: 14))
                                .foregroundStyle(AppTheme.textSecondary)
                                .lineLimit(5)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(AppTheme.surface)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(agent.avatar.color.color.opacity(0.35), lineWidth: 0.9))
                        )

                        HStack(spacing: 10) {
                            TextField(
                                "",
                                text: $question,
                                prompt: Text("Faça uma pergunta paralela...").foregroundColor(AppTheme.textSecondary)
                            )
                            .font(.system(size: 15.5))
                            .foregroundStyle(AppTheme.textPrimary)

                            Button {
                                askSideQuestion()
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(agent.avatar.color.color)
                                        .frame(width: 34, height: 34)
                                    if isLoading {
                                        ProgressView().tint(agent.avatar.color.bubbleTextColor).scaleEffect(0.75)
                                    } else {
                                        Image(systemName: "arrow.up")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(agent.avatar.color.bubbleTextColor)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(isLoading || question.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(AppTheme.surfaceElevated)
                                .overlay(Capsule().stroke(AppTheme.strongBorder, lineWidth: 0.8))
                        )

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 13.5))
                                .foregroundStyle(AppTheme.statusRed)
                        }

                        if !answer.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    AgentAvatarBadge(agent: agent, size: 22)
                                    Text("Resposta rápida (\(store.model(for: agent.modelId).name))")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                MarkdownMessageView(
                                    text: answer,
                                    foregroundColor: AppTheme.textPrimary,
                                    accentColor: agent.avatar.color.color
                                )
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 16).fill(AppTheme.surfaceElevated))
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Pergunta paralela")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func askSideQuestion() {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        let key = store.activeApiKey
        guard !key.isEmpty else {
            errorMessage = OpenRouterError.missingApiKey.localizedDescription
            return
        }

        isLoading = true
        errorMessage = nil
        answer = ""

        Task {
            do {
                let messages = [
                    OpenRouterChatPayloadMessage(
                        role: "system",
                        content: "Responda esta pergunta paralela em português do Brasil de forma concisa, baseando-se no trecho de referência fornecido."
                    ),
                    OpenRouterChatPayloadMessage(
                        role: "user",
                        content: "Trecho de referência:\n\"\(quotedMessage)\"\n\nPergunta: \(q)"
                    )
                ]
                let stream = OpenRouterService.shared.streamChatCompletion(
                    apiKey: key,
                    modelId: agent.modelId,
                    messages: messages,
                    temperature: 0.5
                )
                for try await event in stream {
                    if case .contentDelta(let chunk) = event {
                        self.answer += chunk
                    }
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
            self.isLoading = false
        }
    }
}
