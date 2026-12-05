import SwiftUI

struct ChatView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let agentId: String

    @State private var draftText: String = ""
    @State private var showAttachmentSheet: Bool = false
    @State private var isVoiceMockActive: Bool = false

    private var agent: Agent {
        store.agent(for: agentId) ?? store.agents[0]
    }

    private var accentColor: Color {
        agent.avatar.color.color
    }

    private var activeModel: OpenRouterModel {
        store.model(for: agent.modelId)
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                topHeaderBar
                    .padding(.horizontal, 14)
                    .padding(.top, 6)
                    .padding(.bottom, 8)

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 14) {
                            ForEach(Array(agent.messages.enumerated()), id: \.element.id) { index, message in
                                VStack(alignment: .leading, spacing: 10) {
                                    if let stamp = message.timestampLabel {
                                        Text(stamp)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(AppTheme.textSecondary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 6)
                                    }

                                    if message.sender == .user {
                                        userBubble(message.text)
                                    } else {
                                        assistantMessageBlock(message, index: index)
                                    }
                                }
                                .id(message.id)
                            }

                            if agent.isShowingThinkingIndicator {
                                LiveThinkingIndicatorRow(agent: agent)
                                    .padding(.top, 4)
                                    .id("thinking-row")
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 4)
                        .padding(.bottom, 22)
                    }
                    .onChange(of: agent.messages.count) { _, _ in
                        withAnimation(.easeOut(duration: 0.25)) {
                            if agent.isShowingThinkingIndicator {
                                proxy.scrollTo("thinking-row", anchor: .bottom)
                            } else if let lastId = agent.messages.last?.id {
                                proxy.scrollTo(lastId, anchor: .bottom)
                            }
                        }
                    }
                }

                if isVoiceMockActive {
                    voiceMockBanner
                        .padding(.horizontal, 18)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                bottomComposerBar
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 12)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .confirmationDialog("Anexar à conversa", isPresented: $showAttachmentSheet, titleVisibility: .visible) {
            Button("Foto da Biblioteca (Preview)") {}
            Button("Tirar Foto (Preview)") {}
            Button("Enviar Documento PDF (Preview)") {}
            Button("Cancelar", role: .cancel) {}
        }
    }

    private var topHeaderBar: some View {
        HStack(spacing: 10) {
            GlassCircleButton(systemName: "chevron.left", iconSize: 17, diameter: 42) {
                dismiss()
            }
            .accessibilityIdentifier("chat_back_button")
            .accessibilityLabel("Voltar")

            Spacer()

            Button {
                store.activeSheet = .editAgent(agent)
            } label: {
                HStack(spacing: 10) {
                    AgentAvatarBadge(agent: agent, size: 30)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(agent.name)
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(1)

                        Text(agent.isGroup ? agent.subtitle : "Chat principal · \(activeModel.name)")
                            .font(.system(size: 11.5))
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
                .padding(.leading, 10)
                .padding(.trailing, 16)
                .frame(height: 44)
                .background(
                    ZStack {
                        Capsule().fill(.ultraThinMaterial)
                        Capsule().fill(AppTheme.surfaceElevated.opacity(0.62))
                    }
                )
                .overlay(
                    Capsule()
                        .stroke(AppTheme.strongBorder, lineWidth: 0.8)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chat_header_pill")

            Spacer()

            Menu {
                Button {
                    store.activeSheet = .editAgent(agent)
                } label: {
                    Label("Editar agente e modelo", systemImage: "slider.horizontal.3")
                }

                Button {
                    store.activeSheet = .settings(initialTab: .models)
                } label: {
                    Label("Catálogo OpenRouter", systemImage: "cpu")
                }

                Button(role: .destructive) {
                    store.clearConversation(for: agent.id)
                } label: {
                    Label("Limpar conversa", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(
                        ZStack {
                            Circle().fill(.ultraThinMaterial)
                            Circle().fill(AppTheme.surfaceElevated.opacity(0.55))
                        }
                    )
                    .overlay(
                        Circle()
                            .stroke(AppTheme.strongBorder, lineWidth: 0.8)
                    )
            }
            .accessibilityIdentifier("chat_more_menu")
        }
    }

    private func userBubble(_ text: String) -> some View {
        HStack {
            Spacer(minLength: 52)
            Text(text)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(agent.avatar.color.bubbleTextColor)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.bubbleRadius, style: .continuous)
                        .fill(accentColor)
                )
        }
    }

    private func assistantMessageBlock(_ message: ChatMessage, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let speaker = message.speakerName {
                Text(speaker)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(accentColor)
                    .padding(.leading, 4)
            }

            if let reasoning = message.reasoning {
                ReasoningBlockView(
                    reasoning: reasoning,
                    accentColor: accentColor,
                    toggleIdentifier: "chat_reasoning_toggle_\(index)"
                )
                .padding(.leading, 2)
            }

            HStack {
                Text(message.text)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineSpacing(3)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.bubbleRadius, style: .continuous)
                            .fill(AppTheme.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.bubbleRadius, style: .continuous)
                            .stroke(Color.white.opacity(0.05), lineWidth: 0.7)
                    )

                Spacer(minLength: 42)
            }
        }
    }

    private var voiceMockBanner: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(accentColor)
                .frame(width: 8, height: 8)
            Text("Ditado por voz (simulação visual da Fase 1)")
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Button("Fechar") {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isVoiceMockActive = false
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(accentColor)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(AppTheme.surface)
                .overlay(Capsule().stroke(accentColor.opacity(0.35), lineWidth: 0.8))
        )
    }

    private var bottomComposerBar: some View {
        let canSend = !draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return HStack(spacing: 10) {
            Button {
                showAttachmentSheet = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary.opacity(0.85))
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chat_attach_button")

            TextField(
                "",
                text: $draftText,
                prompt: Text("Perguntar a \(agent.name)").foregroundColor(AppTheme.textSecondary),
                axis: .vertical
            )
            .font(.system(size: 16))
            .foregroundStyle(AppTheme.textPrimary)
            .lineLimit(1...4)
            .accessibilityIdentifier("chat_input_field")

            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                    isVoiceMockActive.toggle()
                }
            } label: {
                Image(systemName: isVoiceMockActive ? "waveform" : "mic")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(isVoiceMockActive ? accentColor : AppTheme.textPrimary.opacity(0.82))
                    .frame(width: 30, height: 34)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chat_mic_button")

            Button {
                if agent.isShowingThinkingIndicator && !canSend {
                    store.stopThinking(for: agent.id)
                } else if canSend {
                    let messageToSend = draftText
                    draftText = ""
                    store.sendMessage(text: messageToSend, to: agent.id)
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(accentColor)
                        .frame(width: 34, height: 34)

                    if agent.isShowingThinkingIndicator && !canSend {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(agent.avatar.color.bubbleTextColor)
                            .frame(width: 11, height: 11)
                    } else {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(agent.avatar.color.bubbleTextColor)
                    }
                }
                .opacity((canSend || agent.isShowingThinkingIndicator) ? 1.0 : 0.72)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chat_send_stop_button")
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .padding(.vertical, 7)
        .background(
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(AppTheme.surfaceElevated.opacity(0.64))
            }
        )
        .overlay(
            Capsule()
                .stroke(AppTheme.strongBorder, lineWidth: 0.9)
        )
        .shadow(color: Color.black.opacity(0.42), radius: 14, x: 0, y: 5)
    }
}
