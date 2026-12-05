import SwiftUI

struct SettingsOpenRouterView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let initialSection: SettingsFocusSection

    @State private var isApiKeyVisible: Bool = false
    @State private var modelSearchText: String = ""
    @State private var selectedTagFilter: CatalogFilter = .all

    enum CatalogFilter: String, CaseIterable, Identifiable {
        case all = "Todos"
        case favorites = "Favoritos"
        case reasoning = "Raciocínio"
        case fast = "Rápido"
        case code = "Código"
        case free = "Grátis"

        var id: String { rawValue }
    }

    private var filteredModels: [OpenRouterModel] {
        let byTag = store.models.filter { model in
            switch selectedTagFilter {
            case .all: return true
            case .favorites: return model.isFavorite
            case .reasoning: return model.tags.contains(.reasoning)
            case .fast: return model.tags.contains(.fast)
            case .code: return model.tags.contains(.code)
            case .free: return model.isFree
            }
        }

        let query = modelSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return byTag }

        return byTag.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.provider.localizedCaseInsensitiveContains(query) ||
            $0.id.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 10)

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 22) {
                            statusBanner
                            apiKeySection
                                .id(SettingsFocusSection.overview)
                            modelsCatalogSection
                                .id(SettingsFocusSection.models)
                            spendingControlSection
                                .id(SettingsFocusSection.spending)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 6)
                        .padding(.bottom, 40)
                    }
                    .onAppear {
                        if initialSection != .overview {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                withAnimation(.easeInOut(duration: 0.35)) {
                                    proxy.scrollTo(initialSection, anchor: .top)
                                }
                            }
                        }
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerBar: some View {
        ZStack {
            Text("Configurações & OpenRouter")
                .font(.system(size: 16.5, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)

            HStack {
                GlassCircleButton(systemName: "xmark", iconSize: 15, diameter: 38) {
                    dismiss()
                }
                .accessibilityIdentifier("settings_close_button")
                .accessibilityLabel("Fechar configurações")

                Spacer()
            }
        }
    }

    private var statusBanner: some View {
        let defaultModel = store.model(for: store.defaultModelId)

        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                AppTheme.openRouterMint.opacity(0.28),
                                AppTheme.openRouterPurple.opacity(0.24)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 48, height: 48)

                Image(systemName: "network")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(AppTheme.openRouterMint)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("OpenRouter API")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.textPrimary)

                    HStack(spacing: 5) {
                        Circle()
                            .fill(store.connectionStatus.badgeColor)
                            .frame(width: 7, height: 7)
                        Text(store.connectionStatus.badgeText)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(store.connectionStatus.badgeColor)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(store.connectionStatus.badgeColor.opacity(0.14))
                    )
                }

                Text("Padrão: \(defaultModel.name) · \(store.models.count) modelos")
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()
        }
        .padding(14)
        .background(cardSurface)
    }

    private var apiKeySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeading(
                title: "Chave de API do OpenRouter",
                subtitle: "Armazenada apenas no Keychain criptografado do seu iPhone."
            )

            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(AppTheme.openRouterMint)

                    Group {
                        if isApiKeyVisible {
                            TextField(
                                "",
                                text: $store.apiKeyInput,
                                prompt: Text("sk-or-v1-...").foregroundColor(AppTheme.textTertiary)
                            )
                        } else {
                            SecureField(
                                "",
                                text: $store.apiKeyInput,
                                prompt: Text("sk-or-v1-...").foregroundColor(AppTheme.textTertiary)
                            )
                        }
                    }
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundStyle(AppTheme.textPrimary)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("settings_api_key_field")

                    Button {
                        isApiKeyVisible.toggle()
                    } label: {
                        Image(systemName: isApiKeyVisible ? "eye.slash" : "eye")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(4)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings_toggle_key_visibility")
                }
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppTheme.background.opacity(0.85))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
                )

                HStack(spacing: 10) {
                    Button {
                        store.saveApiKeySecurely()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 13.5))
                            Text("Salvar com Segurança")
                                .font(.system(size: 13.5, weight: .semibold))
                        }
                        .foregroundStyle(Color(hex: 0x071A14))
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppTheme.openRouterMint)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings_save_key_button")

                    Button {
                        store.testOpenRouterConnection()
                    } label: {
                        HStack(spacing: 6) {
                            if store.connectionStatus == .testing {
                                ProgressView()
                                    .tint(.white)
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "bolt.horizontal.fill")
                                    .font(.system(size: 13))
                            }
                            Text("Testar Conexão")
                                .font(.system(size: 13.5, weight: .semibold))
                        }
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppTheme.surfaceElevated)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(AppTheme.strongBorder, lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings_test_connection_button")
                }

                if let statusMessage = store.statusMessage {
                    HStack(spacing: 8) {
                        Image(systemName: statusIconName)
                            .font(.system(size: 13))
                            .foregroundStyle(store.connectionStatus.badgeColor)
                        Text(statusMessage)
                            .font(.system(size: 12.5))
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                    }
                    .padding(.top, 2)
                }

                if store.hasSavedKey {
                    HStack {
                        Spacer()
                        Button(role: .destructive) {
                            store.removeApiKey()
                        } label: {
                            Label("Remover chave salva", systemImage: "trash")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(AppTheme.statusRed.opacity(0.9))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 2)
                }
            }
            .padding(14)
            .background(cardSurface)
        }
    }

    private var statusIconName: String {
        switch store.connectionStatus {
        case .connected, .saved: return "checkmark.circle.fill"
        case .testing: return "clock.fill"
        case .error: return "exclamationmark.triangle.fill"
        case .idle: return "info.circle.fill"
        }
    }

    private var modelsCatalogSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom) {
                sectionHeading(
                    title: "Modelo Padrão & Catálogo",
                    subtitle: "Escolha o modelo padrão e atualize direto do OpenRouter."
                )

                Spacer()

                Button {
                    store.refreshCatalogFromOpenRouter()
                } label: {
                    HStack(spacing: 5) {
                        if store.isRefreshingModels {
                            ProgressView()
                                .tint(AppTheme.openRouterMint)
                                .scaleEffect(0.75)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        Text("Atualizar")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(AppTheme.openRouterMint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(AppTheme.openRouterMint.opacity(0.14))
                    )
                }
                .buttonStyle(.plain)
                .disabled(store.isRefreshingModels)
                .accessibilityIdentifier("settings_refresh_models_button")
            }

            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14.5))
                    .foregroundStyle(AppTheme.textSecondary)

                TextField(
                    "",
                    text: $modelSearchText,
                    prompt: Text("Buscar DeepSeek, Llama, Qwen, Mistral...").foregroundColor(AppTheme.textSecondary)
                )
                .font(.system(size: 14.5))
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityIdentifier("settings_model_search_field")
            }
            .padding(.horizontal, 13)
            .frame(height: 42)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
            )

            // Filter pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(CatalogFilter.allCases) { filter in
                        let isActive = selectedTagFilter == filter
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                selectedTagFilter = filter
                            }
                        } label: {
                            Text(filter.rawValue)
                                .font(.system(size: 13, weight: isActive ? .semibold : .medium))
                                .foregroundStyle(isActive ? Color(hex: 0x071A14) : AppTheme.textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(isActive ? AppTheme.openRouterMint : AppTheme.surface)
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(isActive ? Color.clear : AppTheme.subtleBorder, lineWidth: 0.8)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Models list
            VStack(spacing: 10) {
                ForEach(filteredModels) { model in
                    ModelCatalogRow(
                        model: model,
                        isSelectedDefault: store.defaultModelId == model.id,
                        onSelectDefault: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                store.selectDefaultModel(model.id)
                            }
                        },
                        onToggleFavorite: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                                store.toggleFavorite(modelId: model.id)
                            }
                        }
                    )
                }
            }
        }
    }

    private var spendingControlSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeading(
                title: "Controle de Gastos",
                subtitle: "Acompanhe o consumo mensal e defina um teto de segurança."
            )

            VStack(spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Uso neste mês")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.textSecondary)
                        Text(store.formattedSpendBRLStyle)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.textPrimary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Tokens processados")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textSecondary)
                        Text(store.formattedTokenSummary)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(AppTheme.openRouterMint)
                    }
                }

                // Visual progress + daily bars
                VStack(alignment: .leading, spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.08))
                                .frame(height: 8)

                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [AppTheme.openRouterMint, AppTheme.openRouterPurple],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(22, geo.size.width * store.spendProgress), height: 8)
                        }
                    }
                    .frame(height: 8)

                    HStack {
                        Text("\(Int(store.spendProgress * 100))% do limite utilizado")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                        Text("Teto: \(store.formattedLimitBRLStyle)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Divider().background(AppTheme.divider)

                Toggle(isOn: $store.monthlyLimitEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Limite mensal opcional")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Bloqueia envios ao atingir o teto definido")
                            .font(.system(size: 12.5))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .tint(AppTheme.openRouterMint)
                .onChange(of: store.monthlyLimitEnabled) { _, _ in
                    store.persistState()
                }

                if store.monthlyLimitEnabled {
                    VStack(spacing: 6) {
                        HStack {
                            Text("Valor máximo mensal")
                                .font(.system(size: 14))
                                .foregroundStyle(AppTheme.textSecondary)
                            Spacer()
                            Text(store.formattedLimitBRLStyle)
                                .font(.system(size: 14.5, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.openRouterMint)
                        }

                        Slider(value: $store.monthlyLimitUSD, in: 5...100, step: 5)
                            .tint(AppTheme.openRouterMint)
                            .onChange(of: store.monthlyLimitUSD) { _, _ in
                                store.persistState()
                            }
                    }
                }

                if store.currentMonthlySpendUSD > 0 && !store.isUITesting {
                    Divider().background(AppTheme.divider)
                    Button {
                        store.resetMonthlyUsage()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 13))
                            Text("Zerar contador mensal local")
                                .font(.system(size: 13.5, weight: .medium))
                            Spacer()
                        }
                        .foregroundStyle(AppTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .background(cardSurface)
        }
    }

    private func sectionHeading(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding(.horizontal, 2)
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

private struct ModelCatalogRow: View {
    let model: OpenRouterModel
    let isSelectedDefault: Bool
    let onSelectDefault: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        Button(action: onSelectDefault) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(model.accentColor.opacity(0.16))
                            .frame(width: 38, height: 38)
                        Image(systemName: model.badgeSymbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(model.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(model.name)
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(AppTheme.textPrimary)

                            if isSelectedDefault {
                                Text("Padrão")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(Color(hex: 0x071A14))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(AppTheme.openRouterMint))
                            }
                        }

                        Text("\(model.provider) · \(model.contextWindow) contexto · \(model.pricePerMillion)")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()

                    Button(action: onToggleFavorite) {
                        Image(systemName: model.isFavorite ? "star.fill" : "star")
                            .font(.system(size: 15.5))
                            .foregroundStyle(model.isFavorite ? AppTheme.statusAmber : AppTheme.textTertiary)
                            .padding(4)
                    }
                    .buttonStyle(.plain)
                }

                Text(model.summary)
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    ForEach(model.tags) { tag in
                        Text(tag.rawValue)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(tag.tintColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(
                                Capsule()
                                    .fill(tag.tintColor.opacity(0.14))
                            )
                    }
                    Spacer()
                    Image(systemName: isSelectedDefault ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18))
                        .foregroundStyle(isSelectedDefault ? AppTheme.openRouterMint : AppTheme.textTertiary)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isSelectedDefault ? AppTheme.surfaceElevated : AppTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        isSelectedDefault ? AppTheme.openRouterMint.opacity(0.55) : AppTheme.subtleBorder,
                        lineWidth: isSelectedDefault ? 1.2 : 0.8
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
