import SwiftUI
import UIKit

struct ChatView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let agentId: String

    @State private var draftText: String = ""
    @State private var showAttachmentSheet: Bool = false
    @State private var showPinnedMessagesSheet: Bool = false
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

    private var pinnedMessages: [ChatMessage] {
        agent.messages.filter { $0.isPinned }
    }

    private var installedSkills: [MarketplaceItem] {
        agent.installedSkillSlugs.compactMap { MarketplaceCatalog.skill(for: $0) }
    }

    private var channelMembers: [Agent] {
        agent.memberAgentIds.compactMap { store.agent(for: $0) }
    }

    var body: some View {
        ZStack {
            (agent.useTintedBackdrop ? agent.avatar.color.darkChatBackdrop : AppTheme.background)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.3), value: agent.useTintedBackdrop)

            VStack(spacing: 0) {
                topHeaderBar
                    .padding(.horizontal, 14)
                    .padding(.top, 6)
                    .padding(.bottom, 8)

                if !pinnedMessages.isEmpty {
                    pinnedBanner
                        .padding(.horizontal, 14)
                        .padding(.bottom, 6)
                }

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
                                        userBubble(message)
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
                        scrollToBottom(proxy: proxy)
                    }
                    .onChange(of: agent.messages.last?.text) { _, _ in
                        scrollToBottom(proxy: proxy)
                    }
                }

                if !store.hasSavedKey && !store.isUITesting {
                    missingKeyHintBar
                        .padding(.horizontal, 16)
                        .padding(.bottom, 6)
                }

                if !store.isUITesting && (!installedSkills.isEmpty || !channelMembers.isEmpty) {
                    quickHelperChipsBar
                        .padding(.bottom, 6)
                }

                if isVoiceMockActive {
                    voiceMockBanner
                        .padding(.horizontal, 18)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                bottomComposerBar
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .onAppear {
            if let pending = store.pendingDraftForAgent, pending.agentId == agentId {
                draftText = pending.text
                store.pendingDraftForAgent = nil
            }
        }
        .sheet(isPresented: $showPinnedMessagesSheet) {
            pinnedMessagesModal
        }
        .confirmationDialog("Anexar à conversa", isPresented: $showAttachmentSheet, titleVisibility: .visible) {
            Button("Inserir exemplo de prompt") {
                draftText = "Resuma os pontos mais importantes em tópicos curtos."
            }
            Button("Configurar OpenRouter") {
                store.activeSheet = .settings(initialTab: .overview)
            }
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
                store.activeSheet = .agentInfo(agentId: agent.id)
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
                    store.activeSheet = .agentInfo(agentId: agent.id)
                } label: {
                    Label("Informações, Skills e Fallback", systemImage: "info.circle")
                }

                Button {
                    store.activeSheet = .editAgent(agent)
                } label: {
                    Label("Editar aparência e prompt", systemImage: "slider.horizontal.3")
                }

                Menu {
                    ForEach(store.models.prefix(12)) { model in
                        Button {
                            store.changeAgentModel(agentId: agent.id, modelId: model.id)
                        } label: {
                            if model.id == agent.modelId {
                                Label(model.name, systemImage: "checkmark")
                            } else {
                                Text("\(model.name) · \(model.pricePerMillion)")
                            }
                        }
                    }
                } label: {
                    Label("Trocar modelo rápido", systemImage: "arrow.triangle.2.circlepath")
                }

                if !pinnedMessages.isEmpty {
                    Button {
                        showPinnedMessagesSheet = true
                    } label: {
                        Label("Mensagens fixadas (\(pinnedMessages.count))", systemImage: "pin.fill")
                    }
                }

                Button {
                    store.activeSheet = .settings(initialTab: .models)
                } label: {
                    Label("Configurações OpenRouter", systemImage: "key.fill")
                }

                Divider()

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

    private var pinnedBanner: some View {
        Button {
            showPinnedMessagesSheet = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "pin.fill")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(accentColor)
                Text(pinnedMessages.last?.text ?? "")
                    .font(.system(size: 12.5))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
                Spacer()
                Text("\(pinnedMessages.count)")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(accentColor)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.surface.opacity(0.92))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.subtleBorder, lineWidth: 0.7))
            )
        }
        .buttonStyle(.plain)
    }

    private var quickHelperChipsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(channelMembers) { member in
                    Button {
                        if !draftText.contains("@\(member.name)") {
                            draftText = "@\(member.name) " + draftText
                        }
                    } label: {
                        HStack(spacing: 5) {
                            ProceduralAvatarView(spec: member.avatar, size: 16)
                            Text("@\(member.name)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(member.avatar.color.color)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(AppTheme.surface))
                        .overlay(Capsule().stroke(member.avatar.color.color.opacity(0.35), lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)
                }

                ForEach(installedSkills) { skill in
                    Button {
                        draftText = skill.examplePrompt
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: skill.iconSymbol)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color(hex: skill.accentHex))
                            Text(skill.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(AppTheme.textPrimary.opacity(0.9))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(AppTheme.surface))
                        .overlay(Capsule().stroke(AppTheme.subtleBorder, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func userBubble(_ message: ChatMessage) -> some View {
        HStack {
            Spacer(minLength: 52)
            HStack(spacing: 5) {
                if message.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(agent.avatar.color.bubbleTextColor.opacity(0.75))
                }
                Text(message.text)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(agent.avatar.color.bubbleTextColor)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.bubbleRadius, style: .continuous)
                    .fill(accentColor)
            )
            .contextMenu {
                Button {
                    UIPasteboard.general.string = message.text
                } label: {
                    Label("Copiar mensagem", systemImage: "doc.on.doc")
                }
                Button {
                    store.togglePinMessage(agentId: agent.id, messageId: message.id)
                } label: {
                    Label(message.isPinned ? "Desafixar" : "Fixar mensagem", systemImage: message.isPinned ? "pin.slash" : "pin")
                }
                Button(role: .destructive) {
                    store.deleteMessage(agentId: agent.id, messageId: message.id)
                } label: {
                    Label("Apagar", systemImage: "trash")
                }
            }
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
                VStack(alignment: .leading, spacing: 10) {
                    if message.isPinned {
                        Label("Fixada", systemImage: "pin.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(accentColor)
                    }

                    MarkdownMessageView(
                        text: message.text,
                        foregroundColor: AppTheme.textPrimary,
                        accentColor: accentColor
                    )

                    if message.isError {
                        Button {
                            store.activeSheet = .settings(initialTab: .overview)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "key.fill")
                                    .font(.system(size: 12, weight: .semibold))
                                Text("Abrir Configurações OpenRouter")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(Color(hex: 0x071A14))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(AppTheme.openRouterMint))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.bubbleRadius, style: .continuous)
                        .fill(message.isError ? AppTheme.statusRed.opacity(0.14) : AppTheme.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.bubbleRadius, style: .continuous)
                        .stroke(
                            message.isError ? AppTheme.statusRed.opacity(0.45) : Color.white.opacity(0.05),
                            lineWidth: message.isError ? 1.0 : 0.7
                        )
                )
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = message.text
                    } label: {
                        Label("Copiar resposta", systemImage: "doc.on.doc")
                    }

                    Button {
                        store.activeSheet = .sideQuestion(agentId: agent.id, quotedMessage: message.text)
                    } label: {
                        Label("Pergunta paralela", systemImage: "arrow.branch")
                    }

                    Button {
                        store.togglePinMessage(agentId: agent.id, messageId: message.id)
                    } label: {
                        Label(message.isPinned ? "Desafixar" : "Fixar mensagem", systemImage: message.isPinned ? "pin.slash" : "pin")
                    }

                    if let reasoning = message.reasoning {
                        Button {
                            UIPasteboard.general.string = reasoning.content
                        } label: {
                            Label("Copiar raciocínio", systemImage: "brain")
                        }
                    }

                    Divider()

                    Button(role: .destructive) {
                        store.deleteMessage(agentId: agent.id, messageId: message.id)
                    } label: {
                        Label("Apagar", systemImage: "trash")
                    }
                }

                Spacer(minLength: 42)
            }
        }
    }

    private var pinnedMessagesModal: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(pinnedMessages) { msg in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(msg.sender == .user ? "Você" : (msg.speakerName ?? agent.name))
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(accentColor)
                                    Spacer()
                                    Button("Desafixar") {
                                        store.togglePinMessage(agentId: agent.id, messageId: msg.id)
                                    }
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(AppTheme.textSecondary)
                                }
                                Text(msg.text)
                                    .font(.system(size: 14.5))
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.surface))
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Mensagens fixadas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { showPinnedMessagesSheet = false }
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var missingKeyHintBar: some View {
        Button {
            store.activeSheet = .settings(initialTab: .overview)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "key.fill")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(AppTheme.openRouterMint)
                Text("Adicione sua chave OpenRouter para conversar ao vivo")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary.opacity(0.9))
                    .lineLimit(1)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                Capsule()
                    .fill(AppTheme.surface)
                    .overlay(Capsule().stroke(AppTheme.openRouterMint.opacity(0.35), lineWidth: 0.8))
            )
        }
        .buttonStyle(.plain)
    }

    private var voiceMockBanner: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(accentColor)
                .frame(width: 8, height: 8)
            Text("Use o microfone nativo do teclado iOS para ditar direto no campo")
                .font(.system(size: 12.5))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Button("OK") {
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
        let isBusy = store.isAgentBusy(agent.id)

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
                if isBusy && !canSend {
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

                    if isBusy && !canSend {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(agent.avatar.color.bubbleTextColor)
                            .frame(width: 11, height: 11)
                    } else {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(agent.avatar.color.bubbleTextColor)
                    }
                }
                .opacity((canSend || isBusy) ? 1.0 : 0.72)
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

    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.22)) {
            if agent.isShowingThinkingIndicator {
                proxy.scrollTo("thinking-row", anchor: .bottom)
            } else if let lastId = agent.messages.last?.id {
                proxy.scrollTo(lastId, anchor: .bottom)
            }
        }
    }
}
