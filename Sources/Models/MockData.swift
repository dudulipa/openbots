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
            isFavorite: true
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
            isFavorite: true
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
            isFavorite: true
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
            isFavorite: true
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
            isFavorite: false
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
            isFavorite: false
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
            isFavorite: false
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
            isFavorite: false
        )
    ]

    static let initialAgents: [Agent] = [
        Agent(
            id: "lancamento-padaria",
            name: "Lançamento Padaria",
            subtitle: "Grupo · 3 agentes",
            avatar: AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
            groupAvatars: [
                AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
                AvatarSpec(style: .plush, shape: .capsule, eyes: .classic, color: .electricViolet),
                AvatarSpec(style: .plush, shape: .cloud, eyes: .wide, color: .hotMagenta),
                AvatarSpec(style: .plush, shape: .circle, eyes: .classic, color: .coralRed)
            ],
            systemPrompt: "Coordene os agentes Chefe, Dados e Texto para planejar o lançamento da padaria artesanal, cardápio inicial e campanha no Instagram.",
            modelId: "deepseek/deepseek-r1",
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
                    text: "Entrega concluída em estágio de rascunho! O agente Texto já preparou 5 legendas para o Instagram e o agente Dados validou a margem dos croissants e pães de fermentação natural.",
                    reasoning: ReasoningStep(
                        durationSeconds: 4,
                        stepCount: 2,
                        content: "1. Consolidei o progresso das entregas de Texto (campanha social) e Dados (planilha de custos).\n2. Verifiquei o prazo de sábado e destaquei apenas os dois itens pendentes para aprovação final."
                    ),
                    speakerName: "Chefe"
                )
            ],
            isShowingThinkingIndicator: false,
            liveThinkingPreview: "Sincronizando agentes do grupo..."
        ),
        Agent(
            id: "chefe",
            name: "Chefe",
            subtitle: "Chat principal · Llama 3.3 70B",
            avatar: AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
            groupAvatars: nil,
            systemPrompt: "Você é um diretor operacional direto e organizado. Resuma prioridades da semana, cobre prazos e sugira próximos passos objetivos.",
            modelId: "meta-llama/llama-3.3-70b-instruct",
            temperature: 0.4,
            lastMessagePreview: "Relatório semanal da equipe — seman...",
            lastDateLabel: "4 de dez.",
            unreadCount: 0,
            messages: [
                ChatMessage(
                    sender: .user,
                    text: "Pode fechar o resumo executivo da semana?",
                    timestampLabel: "Ontem 18:15"
                ),
                ChatMessage(
                    sender: .assistant,
                    text: "Relatório semanal da equipe — semana 49 pronto!\n\n• 4 entregas concluídas no prazo\n• 1 pendência de design aguardando revisão\n• Custo total de API abaixo de US$ 3,00.",
                    reasoning: ReasoningStep(
                        durationSeconds: 2,
                        stepCount: 1,
                        content: "Agrupei os indicadores por entregas, bloqueios e consumo de tokens para facilitar a leitura rápida no celular."
                    )
                )
            ],
            isShowingThinkingIndicator: false,
            liveThinkingPreview: "Organizando prioridades..."
        ),
        Agent(
            id: "dados",
            name: "Dados",
            subtitle: "Chat principal · Qwen 2.5 Coder",
            avatar: AvatarSpec(style: .plush, shape: .capsule, eyes: .classic, color: .electricViolet),
            groupAvatars: nil,
            systemPrompt: "Você analisa planilhas, finanças pessoais e métricas de negócio com clareza, trazendo comparações práticas e números fáceis de entender.",
            modelId: "qwen/qwen-2.5-coder-32b-instruct",
            temperature: 0.2,
            lastMessagePreview: "Pode me chamar quando quiser come...",
            lastDateLabel: "4 de dez.",
            unreadCount: 0,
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
            isShowingThinkingIndicator: false,
            liveThinkingPreview: "Calculando projeções..."
        ),
        Agent(
            id: "pesquisa",
            name: "Pesquisa",
            subtitle: "Chat principal · DeepSeek R1",
            avatar: AvatarSpec(style: .plush, shape: .cloud, eyes: .wide, color: .hotMagenta),
            groupAvatars: nil,
            systemPrompt: "Você faz pesquisas aprofundadas, compara opções com prós e contras e entrega fontes estruturadas sem enrolação.",
            modelId: "deepseek/deepseek-r1",
            temperature: 0.5,
            lastMessagePreview: "Pode me chamar quando quiser — é s...",
            lastDateLabel: "4 de dez.",
            unreadCount: 0,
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
            isShowingThinkingIndicator: false,
            liveThinkingPreview: "Comparando fontes..."
        ),
        Agent(
            id: "texto",
            name: "Texto",
            subtitle: "Chat principal · Mistral Large 2",
            avatar: AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
            groupAvatars: nil,
            systemPrompt: "Você é redator criativo em português brasileiro natural. Cria legendas, e-mails e roteiros com tom humano e envolvente.",
            modelId: "mistralai/mistral-large-2411",
            temperature: 0.85,
            lastMessagePreview: "Pronto — a skill reutilizável legenda-ins...",
            lastDateLabel: "4 de dez.",
            unreadCount: 0,
            messages: [
                ChatMessage(
                    sender: .assistant,
                    text: "Pronto — a skill reutilizável legenda-instagram foi salva no seu estilo direto e acolhedor. Quer testar com uma foto nova?",
                    timestampLabel: "4 de dez.",
                    reasoning: ReasoningStep(
                        durationSeconds: 3,
                        stepCount: 1,
                        content: "Ajustei o tom para português brasileiro natural, evitando clichês corporativos e incluindo chamada curta para ação."
                    )
                )
            ],
            isShowingThinkingIndicator: false,
            liveThinkingPreview: "Escrevendo variações..."
        ),
        Agent(
            id: "planejador-viagens",
            name: "Planejador de viagens",
            subtitle: "Chat principal · Llama 3.3 70B",
            avatar: AvatarSpec(style: .plush, shape: .pentagon, eyes: .tilted, color: .amberGold),
            groupAvatars: nil,
            systemPrompt: "Monte roteiros dia a dia realistas considerando deslocamento, gastronomia local e orçamento estimado.",
            modelId: "meta-llama/llama-3.3-70b-instruct",
            temperature: 0.75,
            lastMessagePreview: "Quando quiser começar, é só escolher...",
            lastDateLabel: "4 de dez.",
            unreadCount: 0,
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
            isShowingThinkingIndicator: false,
            liveThinkingPreview: "Montando roteiro..."
        ),
        Agent(
            id: "guru",
            name: "Guru",
            subtitle: "Chat principal · DeepSeek R1",
            avatar: AvatarSpec(style: .plush, shape: .squircle, eyes: .tilted, color: .mintTeal),
            groupAvatars: nil,
            systemPrompt: "Você é o Guru, um mentor calmo, claro e muito didático. Explica qualquer assunto difícil em português simples e ajuda a tomar decisões melhores.",
            modelId: "deepseek/deepseek-r1",
            temperature: 0.65,
            lastMessagePreview: "Tudo ótimo! E com você? Em que posso...",
            lastDateLabel: "Hoje",
            unreadCount: 0,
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
            liveThinkingPreview: "Estruturando uma explicação clara das habilidades do Guru: organização de ideias, resumos, raciocínio passo a passo e criação de planos práticos..."
        )
    ]

    static let topics: [TopicItem] = [
        TopicItem(
            id: "topic-1",
            title: "Checklist de sábado — Padaria",
            agentName: "Lançamento Padaria",
            avatar: AvatarSpec(style: .plush, shape: .circle, eyes: .tilted, color: .coralRed),
            preview: "2 itens prontos para sua aprovação final",
            timeLabel: "Agora",
            isUnread: true
        ),
        TopicItem(
            id: "topic-2",
            title: "Comparativo de modelos gratuitos",
            agentName: "Pesquisa",
            avatar: AvatarSpec(style: .plush, shape: .cloud, eyes: .wide, color: .hotMagenta),
            preview: "DeepSeek R1 vs Qwen QwQ em português",
            timeLabel: "Ontem",
            isUnread: false
        ),
        TopicItem(
            id: "topic-3",
            title: "Ideias de viagem em julho",
            agentName: "Planejador de viagens",
            avatar: AvatarSpec(style: .plush, shape: .pentagon, eyes: .tilted, color: .amberGold),
            preview: "Roteiro de 5 dias em Gramado e Canela",
            timeLabel: "3 de dez.",
            isUnread: false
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
            title: "Orçamento de API OpenRouter",
            category: "Finanças",
            excerpt: "Preferir modelos rápidos ou gratuitos para tarefas simples e DeepSeek R1 para decisões complexas.",
            updatedLabel: "2 de dez.",
            accentHex: 0x8F62F7
        )
    ]
}
