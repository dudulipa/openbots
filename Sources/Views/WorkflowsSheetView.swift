import SwiftUI

struct WorkflowsSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedWorkflowForRun: WorkflowItem?
    @State private var runInputText: String = ""
    @State private var isCreatingWorkflow = false
    @State private var newName = ""
    @State private var newDescription = ""
    @State private var step1AgentId = "pesquisa"
    @State private var step1Instruction = ""
    @State private var step2AgentId = "texto"
    @State private var step2Instruction = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Encadeie vários agentes em sequência: a saída de cada etapa alimenta automaticamente a próxima no OpenRouter.")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.textSecondary)

                        if isCreatingWorkflow {
                            newWorkflowForm
                        }

                        if let running = selectedWorkflowForRun {
                            workflowRunnerPanel(for: running)
                        }

                        ForEach(store.workflows) { workflow in
                            workflowCard(workflow)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Fluxos de trabalho")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.textPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            isCreatingWorkflow.toggle()
                        }
                    } label: {
                        Image(systemName: isCreatingWorkflow ? "xmark" : "plus")
                            .foregroundStyle(AppTheme.openRouterMint)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func workflowCard(_ workflow: WorkflowItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(workflow.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(workflow.description)
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text(workflow.triggerSummary)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(AppTheme.openRouterPurple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppTheme.openRouterPurple.opacity(0.15)))
            }

            // Visual step chain (ported from OpenBot workflow-steps-list)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(workflow.steps.enumerated()), id: \.element.id) { idx, step in
                    let ag = store.agent(for: step.agentId) ?? store.agents[0]
                    HStack(spacing: 10) {
                        Text("\(idx + 1)")
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(hex: 0x071A14))
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(ag.avatar.color.color))

                        AgentAvatarBadge(agent: ag, size: 24)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(step.title)
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(ag.name)
                                .font(.system(size: 11.5))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Spacer()
                    }
                }
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.background.opacity(0.75))
            )

            HStack {
                if let lastDate = workflow.lastRunDateLabel {
                    Text("Última execução: \(lastDate)")
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()

                Button(role: .destructive) {
                    store.deleteWorkflow(id: workflow.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.textTertiary)
                        .padding(6)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        selectedWorkflowForRun = workflow
                        store.workflowProgress = nil
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 11))
                        Text("Executar Fluxo")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(Color(hex: 0x071A14))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(AppTheme.openRouterMint))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(15)
        .background(cardBg)
    }

    private func workflowRunnerPanel(for workflow: WorkflowItem) -> some View {
        let progress = store.workflowProgress?.workflowId == workflow.id ? store.workflowProgress : nil

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Executar: \(workflow.name)", systemImage: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(AppTheme.openRouterMint)
                Spacer()
                Button("Fechar") {
                    selectedWorkflowForRun = nil
                }
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.textSecondary)
            }

            TextField(
                "",
                text: $runInputText,
                prompt: Text("Digite o tema ou pedido inicial para a Etapa 1...").foregroundColor(AppTheme.textTertiary),
                axis: .vertical
            )
            .font(.system(size: 14.5))
            .foregroundStyle(AppTheme.textPrimary)
            .lineLimit(2...4)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.background))

            Button {
                store.runWorkflow(workflow, initialInput: runInputText)
            } label: {
                HStack {
                    Spacer()
                    if progress?.isRunning == true {
                        ProgressView().tint(Color(hex: 0x071A14)).scaleEffect(0.85)
                        Text("Executando etapa \((progress?.currentStepIndex ?? 0) + 1) de \(workflow.steps.count)...")
                    } else {
                        Image(systemName: "sparkles")
                        Text("Rodar agora no OpenRouter")
                    }
                    Spacer()
                }
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(Color(hex: 0x071A14))
                .frame(height: 44)
                .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.openRouterMint))
            }
            .buttonStyle(.plain)
            .disabled(progress?.isRunning == true)

            if let error = progress?.errorMessage {
                Text(error)
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.statusRed)
            }

            if let outputs = progress?.stepOutputs {
                ForEach(Array(workflow.steps.enumerated()), id: \.element.id) { idx, step in
                    if idx < outputs.count && !outputs[idx].isEmpty {
                        let ag = store.agent(for: step.agentId) ?? store.agents[0]
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                AgentAvatarBadge(agent: ag, size: 20)
                                Text("Etapa \(idx + 1) · \(ag.name)")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(ag.avatar.color.color)
                            }
                            MarkdownMessageView(
                                text: outputs[idx],
                                foregroundColor: AppTheme.textPrimary,
                                accentColor: ag.avatar.color.color
                            )
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.background))
                    }
                }
            }
        }
        .padding(15)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                .fill(AppTheme.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                        .stroke(AppTheme.openRouterMint.opacity(0.45), lineWidth: 1)
                )
        )
    }

    private var newWorkflowForm: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Criar fluxo de 2 etapas")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)

            TextField("", text: $newName, prompt: Text("Nome do fluxo").foregroundColor(AppTheme.textTertiary))
                .font(.system(size: 14.5))
                .foregroundStyle(AppTheme.textPrimary)
                .padding(11)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.background))

            TextField("", text: $newDescription, prompt: Text("Descrição curta").foregroundColor(AppTheme.textTertiary))
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.textPrimary)
                .padding(11)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.background))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Etapa 1")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.openRouterMint)
                    Spacer()
                    Picker("Agente 1", selection: $step1AgentId) {
                        ForEach(store.visibleAgents.filter { !$0.isGroup }) { ag in
                            Text(ag.name).tag(ag.id)
                        }
                    }
                    .tint(AppTheme.textPrimary)
                }
                TextField("", text: $step1Instruction, prompt: Text("Instrução da etapa 1...").foregroundColor(AppTheme.textTertiary))
                    .font(.system(size: 13.5))
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.background))
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Etapa 2")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.openRouterPurple)
                    Spacer()
                    Picker("Agente 2", selection: $step2AgentId) {
                        ForEach(store.visibleAgents.filter { !$0.isGroup }) { ag in
                            Text(ag.name).tag(ag.id)
                        }
                    }
                    .tint(AppTheme.textPrimary)
                }
                TextField("", text: $step2Instruction, prompt: Text("Instrução da etapa 2...").foregroundColor(AppTheme.textTertiary))
                    .font(.system(size: 13.5))
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.background))
            }

            HStack {
                Spacer()
                Button("Salvar Fluxo") {
                    let steps = [
                        WorkflowStepItem(id: UUID().uuidString, title: "Etapa 1", agentId: step1AgentId, instruction: step1Instruction),
                        WorkflowStepItem(id: UUID().uuidString, title: "Etapa 2", agentId: step2AgentId, instruction: step2Instruction)
                    ]
                    store.addWorkflow(name: newName, description: newDescription, steps: steps)
                    newName = ""
                    newDescription = ""
                    step1Instruction = ""
                    step2Instruction = ""
                    isCreatingWorkflow = false
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(hex: 0x071A14))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(AppTheme.openRouterMint))
                .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty || step1Instruction.isEmpty || step2Instruction.isEmpty)
            }
        }
        .padding(14)
        .background(cardBg)
    }

    private var cardBg: some View {
        RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
            .fill(AppTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                    .stroke(AppTheme.subtleBorder, lineWidth: 0.8)
            )
    }
}
