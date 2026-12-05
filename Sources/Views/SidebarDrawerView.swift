import SwiftUI

struct SidebarDrawerView: View {
    @EnvironmentObject private var store: AppStore
    let closeDrawer: () -> Void

    private let workspaceAvatar = AvatarSpec(
        style: .plush,
        shape: .squircle,
        eyes: .classic,
        color: .mintTeal
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerSection
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 22)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 2) {
                    SidebarMenuRow(
                        icon: "checklist",
                        title: "Tópicos",
                        detail: store.unreadTopicsCount > 0 ? "\(store.unreadTopicsCount) não lido" : nil,
                        detailColor: AppTheme.accentBlue
                    ) {
                        openSheetAfterClose(.topics)
                    }
                    .accessibilityIdentifier("sidebar_topics_row")

                    SidebarMenuRow(
                        icon: "calendar.badge.clock",
                        title: "Agenda",
                        detail: store.nextRoutineSummary,
                        detailColor: AppTheme.textSecondary
                    ) {
                        openSheetAfterClose(.routines)
                    }
                    .accessibilityIdentifier("sidebar_routines_row")

                    SidebarMenuRow(
                        icon: "point.3.connected.trianglepath.dotted",
                        title: "Fluxos de trabalho",
                        detail: "\(store.workflows.count)",
                        detailColor: AppTheme.textSecondary
                    ) {
                        openSheetAfterClose(.workflows)
                    }
                    .accessibilityIdentifier("sidebar_workflows_row")

                    SidebarMenuRow(
                        icon: "storefront",
                        title: "Loja",
                        detail: nil,
                        detailColor: AppTheme.textSecondary
                    ) {
                        openSheetAfterClose(.marketplace)
                    }
                    .accessibilityIdentifier("sidebar_marketplace_row")

                    SidebarMenuRow(
                        icon: "chart.xyaxis.line",
                        title: "Uso",
                        detail: store.formattedSpendBRLStyle,
                        detailColor: AppTheme.textSecondary
                    ) {
                        openSheetAfterClose(.usage)
                    }
                    .accessibilityIdentifier("sidebar_usage_row")

                    SidebarMenuRow(
                        icon: "books.vertical",
                        title: "Biblioteca / Memórias",
                        detail: "\(store.memories.count)",
                        detailColor: AppTheme.textSecondary
                    ) {
                        openSheetAfterClose(.library)
                    }
                    .accessibilityIdentifier("sidebar_library_row")

                    Divider()
                        .background(AppTheme.divider)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)

                    SidebarMenuRow(
                        icon: "cpu",
                        title: "Modelos OpenRouter",
                        detail: "\(store.models.count) ativos",
                        detailColor: AppTheme.openRouterMint
                    ) {
                        openSheetAfterClose(.settings(initialTab: .models))
                    }
                    .accessibilityIdentifier("sidebar_models_row")

                    SidebarMenuRow(
                        icon: "gearshape",
                        title: "Configurações",
                        detail: store.hasSavedKey ? "Chave OK" : "Configurar",
                        detailColor: store.hasSavedKey ? AppTheme.openRouterMint : AppTheme.statusAmber
                    ) {
                        openSheetAfterClose(.settings(initialTab: .overview))
                    }
                    .accessibilityIdentifier("sidebar_config_row")
                }
                .padding(.horizontal, 12)
            }

            Spacer(minLength: 12)

            footerSection
                .padding(.horizontal, 20)
                .padding(.bottom, 18)
        }
        .frame(maxHeight: .infinity)
        .background(AppTheme.drawerBackground.ignoresSafeArea())
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(AppTheme.divider)
                .frame(width: 0.7)
                .ignoresSafeArea()
        }
    }

    private var headerSection: some View {
        HStack(spacing: 13) {
            ZStack(alignment: .bottomTrailing) {
                ProceduralAvatarView(spec: workspaceAvatar, size: 46)

                Circle()
                    .fill(store.sidebarStatusDotColor)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(AppTheme.drawerBackground, lineWidth: 2.2)
                    )
                    .offset(x: 2, y: 2)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("OpenBots")
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)

                Text(store.sidebarConnectionSubtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            GlassCircleButton(systemName: "gearshape", iconSize: 17, diameter: 40) {
                openSheetAfterClose(.settings(initialTab: .overview))
            }
            .accessibilityIdentifier("sidebar_settings_button")
            .accessibilityLabel("Abrir configurações")
        }
    }

    private var footerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Pure OpenRouter local budget bar (zero AI subscriptions)
            VStack(alignment: .leading, spacing: 8) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.10))
                            .frame(height: 4.5)

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        AppTheme.openRouterMint,
                                        AppTheme.openRouterPurple
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(22, geo.size.width * max(0.08, store.spendProgress)), height: 4.5)
                    }
                }
                .frame(height: 5)

                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: "network")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.openRouterMint)
                        Text("\(store.formattedSpendBRLStyle) / \(store.formattedLimitBRLStyle)")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(AppTheme.textPrimary.opacity(0.88))
                    }

                    Spacer()

                    Text("OpenRouter")
                        .font(.system(size: 12.5))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Button {
                openSheetAfterClose(.settings(initialTab: .overview))
            } label: {
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color(hex: 0x2C2C30))
                        .frame(width: 36, height: 36)
                        .overlay(
                            Text("E")
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(AppTheme.textPrimary)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text("edumouraom")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(store.hasSavedKey ? "OpenRouter • API Ativa" : "Toque para colar sua chave")
                            .font(.system(size: 12.5))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func openSheetAfterClose(_ sheet: ActiveSheet) {
        closeDrawer()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            store.activeSheet = sheet
        }
    }
}

private struct SidebarMenuRow: View {
    let icon: String
    let title: String
    let detail: String?
    let detailColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 17.5, weight: .regular))
                    .foregroundStyle(AppTheme.textPrimary.opacity(0.88))
                    .frame(width: 24, alignment: .center)

                Text(title)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                if let detail {
                    Text(detail)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(detailColor)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowButtonStyle())
    }
}

private struct SidebarRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(configuration.isPressed ? AppTheme.surfaceElevated : Color.clear)
            )
    }
}
