import SwiftUI

struct RootContainerView: View {
    @EnvironmentObject private var store: AppStore
    @State private var navigationPath = NavigationPath()

    var body: some View {
        GeometryReader { geometry in
            let drawerWidth = min(320, geometry.size.width * 0.83)

            ZStack(alignment: .leading) {
                NavigationStack(path: $navigationPath) {
                    AgentListView(navigationPath: $navigationPath)
                        .navigationDestination(for: String.self) { agentId in
                            ChatView(agentId: agentId)
                        }
                }
                .offset(x: store.isSidebarOpen ? drawerWidth * 0.88 : 0)
                .scaleEffect(store.isSidebarOpen ? 0.965 : 1.0, anchor: .trailing)
                .allowsHitTesting(!store.isSidebarOpen)
                .animation(.spring(response: 0.34, dampingFraction: 0.86), value: store.isSidebarOpen)

                if store.isSidebarOpen {
                    Button {
                        closeSidebar()
                    } label: {
                        Color.black.opacity(0.48)
                            .ignoresSafeArea()
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("sidebar_close_backdrop")
                    .accessibilityLabel("Fechar menu lateral")
                    .transition(.opacity)
                }

                SidebarDrawerView(closeDrawer: closeSidebar)
                    .frame(width: drawerWidth)
                    .offset(x: store.isSidebarOpen ? 0 : -drawerWidth - 16)
                    .shadow(color: Color.black.opacity(store.isSidebarOpen ? 0.55 : 0), radius: 24, x: 8, y: 0)
                    .allowsHitTesting(store.isSidebarOpen)
                    .accessibilityHidden(!store.isSidebarOpen)
                    .animation(.spring(response: 0.34, dampingFraction: 0.86), value: store.isSidebarOpen)
            }
            .gesture(
                DragGesture(minimumDistance: 24, coordinateSpace: .local)
                    .onEnded { value in
                        if !store.isSidebarOpen && navigationPath.isEmpty && value.startLocation.x < 36 && value.translation.width > 60 {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                                store.isSidebarOpen = true
                            }
                        } else if store.isSidebarOpen && value.translation.width < -55 {
                            closeSidebar()
                        }
                    }
            )
        }
        .onChange(of: store.pendingOpenAgentId) { _, targetId in
            guard let targetId else { return }
            store.pendingOpenAgentId = nil
            navigationPath = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                navigationPath.append(targetId)
            }
        }
        .sheet(item: $store.activeSheet) { sheet in
            switch sheet {
            case .createAgent:
                AgentEditorSheet(editingAgent: nil, defaultModelId: store.defaultModelId)
                    .environmentObject(store)

            case .editAgent(let agent):
                AgentEditorSheet(editingAgent: agent, defaultModelId: store.defaultModelId)
                    .environmentObject(store)

            case .agentInfo(let agentId):
                AgentInfoSheet(agentId: agentId)
                    .environmentObject(store)

            case .createChannel:
                ChannelFormSheet()
                    .environmentObject(store)

            case .settings(let initialTab):
                SettingsOpenRouterView(initialSection: initialTab)
                    .environmentObject(store)

            case .topics:
                TopicsSheetView()
                    .environmentObject(store)

            case .routines:
                RoutinesSheetView()
                    .environmentObject(store)

            case .workflows:
                WorkflowsSheetView()
                    .environmentObject(store)

            case .marketplace:
                MarketplaceSheetView()
                    .environmentObject(store)

            case .usage:
                UsageDetailSheetView()
                    .environmentObject(store)

            case .library:
                LibraryMemoriesSheetView()
                    .environmentObject(store)

            case .hiddenChats:
                HiddenChatsSheetView()
                    .environmentObject(store)

            case .sideQuestion(let agentId, let quoted):
                SideQuestionSheet(agentId: agentId, quotedMessage: quoted)
                    .environmentObject(store)
            }
        }
    }

    private func closeSidebar() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            store.isSidebarOpen = false
        }
    }
}
