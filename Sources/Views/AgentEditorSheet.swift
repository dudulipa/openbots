import SwiftUI

struct AgentEditorSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let editingAgent: Agent?

    @State private var name: String
    @State private var avatar: AvatarSpec
    @State private var systemPrompt: String
    @State private var selectedModelId: String
    @State private var backupModelId: String?
    @State private var temperature: Double

    init(editingAgent: Agent? = nil, defaultModelId: String = "deepseek/deepseek-r1") {
        self.editingAgent = editingAgent
        if let agent = editingAgent {
            _name = State(initialValue: agent.name)
            _avatar = State(initialValue: agent.avatar)
            _systemPrompt = State(initialValue: agent.systemPrompt)
            _selectedModelId = State(initialValue: agent.modelId)
            _backupModelId = State(initialValue: agent.backupModelId)
            _temperature = State(initialValue: agent.temperature)
        } else {
            _name = State(initialValue: "")
            _avatar = State(initialValue: AvatarSpec(
                style: .plush,
                shape: .triangle,
                eyes: .asymmetric,
                color: .hotMagenta
            ))
            _systemPrompt = State(initialValue: "")
            _selectedModelId = State(initialValue: defaultModelId)
            _backupModelId = State(initialValue: "meta-llama/llama-3.3-70b-instruct")
            _temperature = State(initialValue: 0.7)
        }
    }

    private var accentColor: Color {
        avatar.color.color
    }

    private let shapeColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)
    private let eyeColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)
    private let colorColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 9)

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.background.ignoresSafeArea()

            // Dynamic top ambient backdrop glow matching reference screenshot 3
            RadialGradient(
                colors: [
                    accentColor.opacity(0.28),
                    accentColor.opacity(0.08),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.14),
                startRadius: 12,
                endRadius: 270
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.35), value: avatar.color)

            VStack(spacing: 0) {
                headerBar
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 8)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        heroPreviewSection
                        nameSection
                        styleSection
                        shapeSection
                        eyesSection
                        colorSection
                        promptSection
                        brainSection

                        if let editingAgent, store.agents.count > 1 {
                            Button(role: .destructive) {
                                store.deleteAgent(agentId: editingAgent.id)
                                dismiss()
                            } label: {
                                HStack {
                                    Spacer()
                                    Label("Excluir agente", systemImage: "trash")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(AppTheme.statusRed)
                                    Spacer()
                                }
                                .frame(height: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: AppTheme.controlRadius, style: .continuous)
                                        .fill(AppTheme.statusRed.opacity(0.12))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: AppTheme.controlRadius, style: .continuous)
                                                .stroke(AppTheme.statusRed.opacity(0.32), lineWidth: 0.8)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .padding(.bottom, 40)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerBar: some View {
        ZStack {
            Text(editingAgent == nil ? "Criar um agente" : "Editar agente")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)

            HStack {
                GlassCircleButton(systemName: "xmark", iconSize: 15, diameter: 38) {
                    dismiss()
                }
                .accessibilityIdentifier("editor_close_button")
                .accessibilityLabel("Fechar")

                Spacer()

                Button {
                    store.saveAgent(
                        existingId: editingAgent?.id,
                        name: name,
                        avatar: avatar,
                        systemPrompt: systemPrompt,
                        modelId: selectedModelId,
                        backupModelId: backupModelId,
                        temperature: temperature
                    )
                    dismiss()
                } label: {
                    Text("Salvar")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(avatar.color.bubbleTextColor)
                        .padding(.horizontal, 16)
                        .frame(height: 36)
                        .background(Capsule().fill(accentColor))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("editor_save_button")
            }
        }
    }

    private var heroPreviewSection: some View {
        VStack(spacing: 8) {
            ProceduralAvatarView(
                spec: avatar,
                size: 122,
                showAmbientGlow: true,
                isAnimated: true
            )
            .id("\(avatar.style.rawValue)-\(avatar.shape.rawValue)")
            .transition(.scale(scale: 0.92).combined(with: .opacity))
            .animation(.spring(response: 0.35, dampingFraction: 0.78), value: avatar)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 164)
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Nome")

            TextField(
                "",
                text: $name,
                prompt: Text("Dê um nome ao seu agente").foregroundColor(AppTheme.textSecondary)
            )
            .font(.system(size: 16))
            .foregroundStyle(AppTheme.textPrimary)
            .padding(.horizontal, 16)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.controlRadius, style: .continuous)
                    .fill(AppTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.controlRadius, style: .continuous)
                    .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
            )
            .accessibilityIdentifier("editor_name_field")
        }
    }

    private var styleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Estilo")

            HStack(spacing: 4) {
                ForEach(AvatarStyle.allCases) { styleOption in
                    let isSelected = avatar.style == styleOption
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            avatar.style = styleOption
                        }
                    } label: {
                        Text(styleOption.title)
                            .font(.system(size: 15, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? AppTheme.textPrimary : AppTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background(
                                Capsule()
                                    .fill(isSelected ? Color(hex: 0x3A3A3F) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("editor_style_\(styleOption.rawValue)")
                }
            }
            .padding(4)
            .background(
                Capsule()
                    .fill(AppTheme.surface)
            )
            .overlay(
                Capsule()
                    .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
            )
        }
    }

    private var shapeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                sectionLabel("Forma")
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        avatar = AvatarSpec(
                            style: avatar.style,
                            shape: AvatarShape.allCases.randomElement() ?? .triangle,
                            eyes: AvatarEyeStyle.allCases.randomElement() ?? .asymmetric,
                            color: AvatarColor.allCases.randomElement() ?? .hotMagenta
                        )
                    }
                } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(6)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("editor_shuffle_button")
                .accessibilityLabel("Sortear visual")
            }

            LazyVGrid(columns: shapeColumns, spacing: 10) {
                ForEach(AvatarShape.allCases) { shapeOption in
                    let isSelected = avatar.shape == shapeOption
                    let previewSpec = AvatarSpec(
                        style: avatar.style,
                        shape: shapeOption,
                        eyes: avatar.eyes,
                        color: avatar.color
                    )
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.8)) {
                            avatar.shape = shapeOption
                        }
                    } label: {
                        ProceduralAvatarView(spec: previewSpec, size: 38)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isSelected ? Color(hex: 0x2E2E33) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(isSelected ? Color.white.opacity(0.16) : Color.clear, lineWidth: 0.8)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("editor_shape_\(shapeOption.rawValue)")
                }
            }
            .padding(12)
            .background(cardSurface)
        }
    }

    private var eyesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Olhos")

            LazyVGrid(columns: eyeColumns, spacing: 10) {
                ForEach(AvatarEyeStyle.allCases) { eyeOption in
                    let isSelected = avatar.eyes == eyeOption
                    let previewSpec = AvatarSpec(
                        style: avatar.style,
                        shape: avatar.shape,
                        eyes: eyeOption,
                        color: avatar.color
                    )
                    Button {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                            avatar.eyes = eyeOption
                        }
                    } label: {
                        ProceduralAvatarView(spec: previewSpec, size: 34)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isSelected ? Color(hex: 0x2E2E33) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(isSelected ? Color.white.opacity(0.16) : Color.clear, lineWidth: 0.8)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("editor_eye_\(eyeOption.rawValue)")
                }
            }
            .padding(12)
            .background(cardSurface)
        }
    }

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Cor")

            LazyVGrid(columns: colorColumns, spacing: 12) {
                ForEach(AvatarColor.allCases) { colorOption in
                    let isSelected = avatar.color == colorOption
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            avatar.color = colorOption
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(colorOption.color)
                                .frame(width: 26, height: 26)

                            if isSelected {
                                Circle()
                                    .stroke(Color.white, lineWidth: 2.2)
                                    .frame(width: 33, height: 33)
                            }
                        }
                        .frame(height: 34)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("editor_color_\(colorOption.rawValue)")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .background(cardSurface)
        }
    }

    private var promptSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Em que este agente deve ajudar?")

            ZStack(alignment: .topLeading) {
                if systemPrompt.isEmpty {
                    Text("Planejar viagens, comparar opções ou ajudar no trabalho do dia a dia.")
                        .font(.system(size: 15.5))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $systemPrompt)
                    .font(.system(size: 15.5))
                    .foregroundStyle(AppTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .frame(minHeight: 108)
                    .accessibilityIdentifier("editor_prompt_field")
            }
            .background(cardSurface)
        }
    }

    private var brainSection: some View {
        let selectedModel = store.model(for: selectedModelId)

        return VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Cérebro (OpenRouter)")

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Modelo")
                            .font(.system(size: 15.5, weight: .medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(selectedModel.provider)
                            .font(.system(size: 12.5))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()

                    Menu {
                        ForEach(store.models) { model in
                            Button {
                                selectedModelId = model.id
                            } label: {
                                if model.id == selectedModelId {
                                    Label("\(model.name) · \(model.pricePerMillion)", systemImage: "checkmark")
                                } else {
                                    Text("\(model.name) · \(model.pricePerMillion)")
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(selectedModel.name)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(accentColor)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            Capsule()
                                .fill(AppTheme.surfaceElevated)
                        )
                    }
                    .accessibilityIdentifier("editor_model_picker")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)

                Divider()
                    .background(AppTheme.divider)
                    .padding(.horizontal, 16)

                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Modelo reserva (Fallback)")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Backup automático no OpenRouter")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()

                    Menu {
                        Button("Nenhum") {
                            backupModelId = nil
                        }
                        ForEach(store.models) { model in
                            Button {
                                backupModelId = model.id
                            } label: {
                                if model.id == backupModelId {
                                    Label(model.name, systemImage: "checkmark")
                                } else {
                                    Text("\(model.name) · \(model.pricePerMillion)")
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(backupModelId.map { store.model(for: $0).name } ?? "Desativado")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(backupModelId != nil ? AppTheme.textPrimary : AppTheme.textSecondary)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6.5)
                        .background(Capsule().fill(AppTheme.surfaceElevated))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                Divider()
                    .background(AppTheme.divider)
                    .padding(.horizontal, 16)

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Criatividade (Temperatura)")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.textPrimary)

                        Spacer()

                        Text(String(format: "%.1f · %@", temperature, creativityLabel))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(accentColor)
                    }

                    Slider(value: $temperature, in: 0.0...1.0, step: 0.1)
                        .tint(accentColor)
                        .accessibilityIdentifier("editor_temperature_slider")

                    HStack {
                        Text("Mais preciso")
                            .font(.system(size: 11.5))
                            .foregroundStyle(AppTheme.textTertiary)
                        Spacer()
                        Text("Mais criativo")
                            .font(.system(size: 11.5))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(cardSurface)
        }
    }

    private var creativityLabel: String {
        switch temperature {
        case ..<0.35: return "Preciso"
        case 0.35..<0.75: return "Equilibrado"
        default: return "Criativo"
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13.5, weight: .medium))
            .foregroundStyle(AppTheme.textSecondary)
            .padding(.leading, 4)
    }

    private var cardSurface: some View {
        RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
            .fill(AppTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                    .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
            )
    }
}
