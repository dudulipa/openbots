import Foundation

enum MockData {
    static let openRouterModels: [OpenRouterModel] = [
        OpenRouterModel(
            id: "deepseek/deepseek-r1",
            name: "DeepSeek R1",
            provider: "DeepSeek",
            contextWindow: "128K",
            pricePerMillion: "US$ 0,55 / 1M",
            isFree: false,
            tags: [.reasoning, .code],
            summary: "Raciocínio profundo passo a passo com ótimo custo-benefício.",
            badgeSymbol: "brain.head.profile",
            accentHex: 0x32C49A,
            isFavorite: true,
            promptPricePerMillionUSD: 0.55,
            completionPricePerMillionUSD: 2.19
        ),
        OpenRouterModel(
            id: "deepseek/deepseek-r1:free",
            name: "DeepSeek R1 (Grátis)",
            provider: "DeepSeek",
            contextWindow: "128K",
            pricePerMillion: "Grátis",
            isFree: true,
            tags: [.reasoning, .free],
            summary: "Versão gratuita comunitária para explorar raciocínio avançado.",
            badgeSymbol: "sparkles",
            accentHex: 0x4ADE80,
            isFavorite: true,
            promptPricePerMillionUSD: 0,
            completionPricePerMillionUSD: 0
        ),
        OpenRouterModel(
            id: "meta-llama/llama-3.3-70b-instruct",
            name: "Llama 3.3 70B",
            provider: "Meta",
            contextWindow: "131K",
            pricePerMillion: "US$ 0,12 / 1M",
            isFree: false,
            tags: [.fast],
            summary: "Excelente português fluente, respostas rápidas e muito versátil.",
            badgeSymbol: "bolt.fill",
            accentHex: 0x38BDF8,
            isFavorite: true,
            promptPricePerMillionUSD: 0.12,
            completionPricePerMillionUSD: 0.30
        ),
        OpenRouterModel(
            id: "qwen/qwen-2.5-coder-32b-instruct",
            name: "Qwen 2.5 Coder 32B",
            provider: "Alibaba Qwen",
            contextWindow: "128K",
            pricePerMillion: "US$ 0,07 / 1M",
            isFree: false,
            tags: [.code, .fast],
            summary: "Especialista em arquitetura, análise de dados e código limpo.",
            badgeSymbol: "chevron.left.forwardslash.chevron.right",
            accentHex: 0x8F62F7,
            isFavorite: true,
            promptPricePerMillionUSD: 0.07,
            completionPricePerMillionUSD: 0.16
        ),
        OpenRouterModel(
            id: "qwen/qwq-32b:free",
            name: "Qwen QwQ 32B",
            provider: "Alibaba Qwen",
            contextWindow: "131K",
            pricePerMillion: "Grátis",
            isFree: true,
            tags: [.reasoning, .free],
            summary: "Modelo leve de raciocínio lógico ideal para testes sem custo.",
            badgeSymbol: "lightbulb.fill",
            accentHex: 0xA78BFA,
            isFavorite: false,
            promptPricePerMillionUSD: 0,
            completionPricePerMillionUSD: 0
        ),
        OpenRouterModel(
            id: "mistralai/mistral-large-2411",
            name: "Mistral Large 2",
            provider: "Mistral AI",
            contextWindow: "128K",
            pricePerMillion: "US$ 2,00 / 1M",
            isFree: false,
            tags: [.code, .reasoning],
            summary: "Ótima escrita em idiomas latinos, resumos executivos e precisão.",
            badgeSymbol: "wind",
            accentHex: 0xF0B829,
            isFavorite: false,
            promptPricePerMillionUSD: 2.00,
            completionPricePerMillionUSD: 6.00
        ),
        OpenRouterModel(
            id: "google/gemma-3-27b-it:free",
            name: "Gemma 3 27B",
            provider: "Google",
            contextWindow: "128K",
            pricePerMillion: "Grátis",
            isFree: true,
            tags: [.fast, .vision, .free],
            summary: "Modelo aberto multimodal do Google com respostas ágeis.",
            badgeSymbol: "diamond.fill",
            accentHex: 0x3B82F6,
            isFavorite: false,
            promptPricePerMillionUSD: 0,
            completionPricePerMillionUSD: 0
        ),
        OpenRouterModel(
            id: "deepseek/deepseek-chat-v3",
            name: "DeepSeek V3",
            provider: "DeepSeek",
            contextWindow: "128K",
            pricePerMillion: "US$ 0,27 / 1M",
            isFree: false,
            tags: [.fast, .code],
            summary: "Equilíbrio entre velocidade, criatividade e baixo custo diário.",
            badgeSymbol: "flame.fill",
            accentHex: 0xEC8422,
            isFavorite: false,
            promptPricePerMillionUSD: 0.27,
            completionPricePerMillionUSD: 1.10
        )
    ]

    static let initialAgents: [Agent] = [
        Agent(
            id: "lancamento-padaria",
            name: "Lançamento Padaria",
            subtitle: "Canal · 3 agentes",
            avatar: AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
            groupAvatars: [
                AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
                AvatarSpec(style: .plush, shape: .capsule, eyes: .classic, color: .electricViolet),
                AvatarSpec(style: .plush, shape: .cloud, eyes: .wide, color: .hotMagenta),
                AvatarSpec(style: .plush, shape: .circle, eyes: .classic, color: .coralRed)
            ],
            memberAgentIds: ["chefe", "dados", "texto"],
            systemPrompt: "Canal multi-agente coordenando Chefe, Dados e Texto para planejar o lançamento da padaria artesanal, cardápio inicial e campanha no Instagram.",
            modelId: "deepseek/deepseek-r1",
            backupModelId: "meta-llama/llama-3.3-70b-instruct",
            temperature: 0.7,
            lastMessagePreview: "Entrega concluída em estágio de rascu...",
            lastDateLabel: "4 de dez.",
            unreadCount: 1,
            messages: [
                ChatMessage(
                    sender: .user,
                    text: "Pessoal, como está o checklist para a inauguração de sábado?",
                    timestampLabel: "Hoje 09:40"
                ),
                ChatMessage(
                    sender: .assistant,
                    text: "Entrega concluída em estágio de rascunho! O agente **Texto** já preparou 5 legendas para o Instagram e o agente **Dados** validou a margem dos croissants e pães de fermentação natural.",
                    reasoning: ReasoningStep(
                        durationSeconds: 4,
                        stepCount: 2,
                        content: "1. Consolidei o progresso das entregas de Texto (campanha social) e Dados (planilha de custos).\n2. Verifiquei o prazo de sábado e destaquei apenas os dois itens pendentes para aprovação final."
                    ),
                    speakerName: "Chefe"
                )
            ],
            isShowingThinkingIndicator: false,
            liveThinkingPreview: "Sincronizando agentes do canal...",
            installedSkillSlugs: ["launch-notes", "meeting-actions"]
        ),
        Agent(
            id: "chefe",
            name: "Chefe",
            subtitle: "Chat principal · Llama 3.3 70B",
            avatar: AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
            systemPrompt: "Você é um diretor operacional direto e organizado. Resuma prioridades da semana, cobre prazos e sugira próximos passos objetivos em português do Brasil.",
            modelId: "meta-llama/llama-3.3-70b-instruct",
            backupModelId: "deepseek/deepseek-r1:free",
            temperature: 0.4,
            lastMessagePreview: "Relatório semanal da equipe — seman...",
            lastDateLabel: "4 de dez.",
            messages: [
                ChatMessage(
                    sender: .user,
                    text: "Pode fechar o resumo executivo da semana?",
                    timestampLabel: "Ontem 18:15"
                ),
                ChatMessage(
                    sender: .assistant,
                    text: "Relatório semanal da equipe — semana 49 pronto!\n\n- **4 entregas** concluídas no prazo\n- **1 pendência** de design aguardando revisão\n- Custo total de OpenRouter abaixo de US$ 3,00.",
                    reasoning: ReasoningStep(
                        durationSeconds: 2,
                        stepCount: 1,
                        content: "Agrupei os indicadores por entregas, bloqueios e consumo de tokens para facilitar a leitura rápida no celular."
                    )
                )
            ],
            liveThinkingPreview: "Organizando prioridades...",
            installedSkillSlugs: ["daily-brief", "meeting-actions"]
        ),
        Agent(
            id: "dados",
            name: "Dados",
            subtitle: "Chat principal · Qwen 2.5 Coder",
            avatar: AvatarSpec(style: .plush, shape: .capsule, eyes: .classic, color: .electricViolet),
            systemPrompt: "Você analisa planilhas, finanças pessoais e métricas de negócio com clareza, trazendo comparações práticas e números fáceis de entender.",
            modelId: "qwen/qwen-2.5-coder-32b-instruct",
            backupModelId: "deepseek/deepseek-r1:free",
            temperature: 0.2,
            lastMessagePreview: "Pode me chamar quando quiser come...",
            lastDateLabel: "4 de dez.",
            messages: [
                ChatMessage(
                    sender: .assistant,
                    text: "Pode me chamar quando quiser começar a revisar seus números, custos mensais ou gráficos de desempenho.",
                    timestampLabel: "4 de dez.",
                    reasoning: ReasoningStep(
                        durationSeconds: 1,
                        stepCount: 1,
                        content: "Ambiente de análise inicializado em modo conciso."
                    )
                )
            ],
            liveThinkingPreview: "Calculando projeções...",
            installedSkillSlugs: ["spend-audit"]
        ),
        Agent(
            id: "pesquisa",
            name: "Pesquisa",
            subtitle: "Chat principal · DeepSeek R1",
            avatar: AvatarSpec(style: .plush, shape: .cloud, eyes: .wide, color: .hotMagenta),
            systemPrompt: "Você faz pesquisas aprofundadas, compara opções com prós e contras e entrega análises estruturadas sem enrolação.",
            modelId: "deepseek/deepseek-r1",
            backupModelId: "qwen/qwq-32b:free",
            temperature: 0.5,
            lastMessagePreview: "Pode me chamar quando quiser — é s...",
            lastDateLabel: "4 de dez.",
            messages: [
                ChatMessage(
                    sender: .assistant,
                    text: "Pode me chamar quando quiser — é só mandar o tema ou dois produtos que eu monto um comparativo completo para você.",
                    timestampLabel: "4 de dez.",
                    reasoning: ReasoningStep(
                        durationSeconds: 2,
                        stepCount: 1,
                        content: "Preparando estrutura de comparação objetiva com critérios de preço, qualidade e durabilidade."
                    )
                )
            ],
            liveThinkingPreview: "Comparando evidências...",
            installedSkillSlugs: ["evidence-brief"]
        ),
        Agent(
            id: "texto",
            name: "Texto",
            subtitle: "Chat principal · Mistral Large 2",
            avatar: AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
            systemPrompt: "Você é redator criativo em português brasileiro natural. Cria legendas, e-mails e roteiros com tom humano e envolvente.",
            modelId: "mistralai/mistral-large-2411",
            backupModelId: "meta-llama/llama-3.3-70b-instruct",
            temperature: 0.85,
            lastMessagePreview: "Pronto — a skill reutilizável legenda-ins...",
            lastDateLabel: "4 de dez.",
            messages: [
                ChatMessage(
                    sender: .assistant,
                    text: "Pronto — a skill reutilizável **Notas de Lançamento** foi ativada no seu estilo direto e acolhedor. Quer testar com uma ideia nova?",
                    timestampLabel: "4 de dez.",
                    reasoning: ReasoningStep(
                        durationSeconds: 3,
                        stepCount: 1,
                        content: "Ajustei o tom para português brasileiro natural, evitando clichês corporativos e incluindo chamada curta para ação."
                    )
                )
            ],
            liveThinkingPreview: "Escrevendo variações...",
            installedSkillSlugs: ["launch-notes"]
        ),
        Agent(
            id: "planejador-viagens",
            name: "Planejador de viagens",
            subtitle: "Chat principal · Llama 3.3 70B",
            avatar: AvatarSpec(style: .plush, shape: .pentagon, eyes: .tilted, color: .amberGold),
            systemPrompt: "Monte roteiros dia a dia realistas considerando deslocamento, gastronomia local e orçamento estimado.",
            modelId: "meta-llama/llama-3.3-70b-instruct",
            backupModelId: "google/gemma-3-27b-it:free",
            temperature: 0.75,
            lastMessagePreview: "Quando quiser começar, é só escolher...",
            lastDateLabel: "4 de dez.",
            messages: [
                ChatMessage(
                    sender: .assistant,
                    text: "Quando quiser começar, é só escolher o destino, quantos dias vai ficar e seu estilo de viagem!",
                    timestampLabel: "4 de dez.",
                    reasoning: ReasoningStep(
                        durationSeconds: 1,
                        stepCount: 1,
                        content: "Pronto para estruturar roteiro equilibrado entre passeios, descanso e boa comida."
                    )
                )
            ],
            liveThinkingPreview: "Montando roteiro..."
        ),
        Agent(
            id: "guru",
            name: "Guru",
            subtitle: "Chat principal · DeepSeek R1",
            avatar: AvatarSpec(style: .plush, shape: .squircle, eyes: .tilted, color: .mintTeal),
            systemPrompt: "Você é o Guru, um mentor calmo, claro e muito didático. Explica qualquer assunto difícil em português simples e ajuda a tomar decisões melhores.",
            modelId: "deepseek/deepseek-r1",
            backupModelId: "deepseek/deepseek-r1:free",
            temperature: 0.65,
            lastMessagePreview: "Tudo ótimo! E com você? Em que posso...",
            lastDateLabel: "Hoje",
            messages: [
                ChatMessage(
                    sender: .user,
                    text: "olá, teste",
                    timestampLabel: "Hoje 01:03"
                ),
                ChatMessage(
                    sender: .assistant,
                    text: "Olá! Tudo bem? Como posso ajudar?",
                    reasoning: ReasoningStep(
                        durationSeconds: 3,
                        stepCount: 1,
                        content: "O usuário está fazendo uma saudação rápida de teste em português. Vou responder de forma leve, acolhedora e direta, deixando espaço aberto para a próxima pergunta."
                    )
                ),
                ChatMessage(
                    sender: .user,
                    text: "tudo bom?"
                ),
                ChatMessage(
                    sender: .assistant,
                    text: "Tudo ótimo! E com você? Em que posso ajudar hoje?",
                    reasoning: ReasoningStep(
                        durationSeconds: 2,
                        stepCount: 1,
                        content: "Manter conversa natural e amigável em português brasileiro, sem formalidade excessiva, incentivando o usuário a dizer o que precisa."
                    )
                ),
                ChatMessage(
                    sender: .user,
                    text: "conta mais sobre oque vc pode fazer"
                )
            ],
            isShowingThinkingIndicator: true,
            liveThinkingPreview: "Estruturando uma explicação clara das habilidades do Guru: organização de ideias, resumos, raciocínio passo a passo e criação de planos práticos...",
            installedSkillSlugs: ["decision-quality-check"]
        )
    ]

    static let topics: [TopicItem] = [
        TopicItem(
            id: "topic-1",
            title: "Checklist de sábado — Padaria",
            agentId: "lancamento-padaria",
            agentName: "Lançamento Padaria",
            avatar: AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
            preview: "2 itens prontos para sua aprovação final",
            timeLabel: "Agora",
            isUnread: true,
            isCompleted: false
        ),
        TopicItem(
            id: "topic-2",
            title: "Comparativo de modelos gratuitos",
            agentId: "pesquisa",
            agentName: "Pesquisa",
            avatar: AvatarSpec(style: .plush, shape: .cloud, eyes: .wide, color: .hotMagenta),
            preview: "DeepSeek R1 vs Qwen QwQ em português",
            timeLabel: "Ontem",
            isUnread: false,
            isCompleted: false
        ),
        TopicItem(
            id: "topic-3",
            title: "Ideias de viagem em julho",
            agentId: "planejador-viagens",
            agentName: "Planejador de viagens",
            avatar: AvatarSpec(style: .plush, shape: .pentagon, eyes: .tilted, color: .amberGold),
            preview: "Roteiro de 5 dias em Gramado e Canela",
            timeLabel: "3 de dez.",
            isUnread: false,
            isCompleted: true
        )
    ]

    static let memories: [MemoryItem] = [
        MemoryItem(
            id: "mem-1",
            title: "Estilo de comunicação preferido",
            category: "Preferência",
            excerpt: "Sempre responder em português do Brasil simples, direto e sem jargão desnecessário.",
            updatedLabel: "Atualizado hoje",
            accentHex: 0x2DBB98
        ),
        MemoryItem(
            id: "mem-2",
            title: "Projeto Padaria Artesanal",
            category: "Projeto",
            excerpt: "Inauguração planejada para sábado, foco em pães de fermentação natural e café especial.",
            updatedLabel: "4 de dez.",
            accentHex: 0xE84435
        ),
        MemoryItem(
            id: "mem-3",
            title: "Estratégia OpenRouter",
            category: "Finanças",
            excerpt: "Usar modelos rápidos ou gratuitos para tarefas do dia a dia e DeepSeek R1 para decisões complexas.",
            updatedLabel: "2 de dez.",
            accentHex: 0x8F62F7
        )
    ]

    static let routines: [RoutineItem] = [
        RoutineItem(
            id: "routine-1",
            title: "Resumo semanal de prioridades",
            agentId: "chefe",
            scheduleSummary: "seg. às 09:00",
            prompt: "Monte um resumo curto e objetivo com as 3 principais prioridades para começar bem a semana e 1 ponto de atenção.",
            isEnabled: true,
            lastRunLabel: "Última: seg. 09:00"
        ),
        RoutineItem(
            id: "routine-2",
            title: "Ideia rápida de conteúdo",
            agentId: "texto",
            scheduleSummary: "qua. e sex. às 10:00",
            prompt: "Sugira 2 ideias criativas e curtas de post para Instagram com gancho forte e chamada para ação natural.",
            isEnabled: true,
            lastRunLabel: nil
        ),
        RoutineItem(
            id: "routine-3",
            title: "Check-in de gastos do mês",
            agentId: "dados",
            scheduleSummary: "todo dia 01 às 08:30",
            prompt: "Faça um checklist rápido de 4 perguntas para eu revisar minhas assinaturas e gastos fixos do mês.",
            isEnabled: false,
            lastRunLabel: nil
        )
    ]

    static let workflows: [WorkflowItem] = [
        WorkflowItem(
            id: "wf-campaign",
            name: "Pesquisa → Copy → Revisão",
            description: "Pesquisa tendências, escreve o texto final e passa pelo Chefe para aprovar.",
            triggerSummary: "Manual · 3 etapas",
            steps: [
                WorkflowStepItem(
                    id: "wf-s1",
                    title: "Levantar ângulos e benefícios",
                    agentId: "pesquisa",
                    instruction: "Liste 3 argumentos fortes e diferenciais claros para o tema enviado pelo usuário."
                ),
                WorkflowStepItem(
                    id: "wf-s2",
                    title: "Redigir post e legenda",
                    agentId: "texto",
                    instruction: "Transforme os argumentos recebidos em 1 texto curto para WhatsApp e 1 legenda pronta para Instagram."
                ),
                WorkflowStepItem(
                    id: "wf-s3",
                    title: "Checklist final de qualidade",
                    agentId: "chefe",
                    instruction: "Revise o material produzido, sugira 1 ajuste de clareza e entregue a versão final pronta para publicar."
                )
            ],
            lastRunSummary: nil,
            lastRunDateLabel: nil
        ),
        WorkflowItem(
            id: "wf-decision",
            name: "Análise de Decisão Completa",
            description: "Dados estima números e o Guru avalia riscos e entrega o veredito.",
            triggerSummary: "Manual · 2 etapas",
            steps: [
                WorkflowStepItem(
                    id: "wf-d1",
                    title: "Números e viabilidade",
                    agentId: "dados",
                    instruction: "Estruture custos, retorno estimado e 3 métricas-chave para avaliar a ideia."
                ),
                WorkflowStepItem(
                    id: "wf-d2",
                    title: "Veredito e próximos passos",
                    agentId: "guru",
                    instruction: "Com base na análise numérica recebida, aponte riscos ocultos e recomende o melhor próximo passo prático."
                )
            ],
            lastRunSummary: nil,
            lastRunDateLabel: nil
        )
    ]
}
