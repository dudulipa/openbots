import Foundation

// MARK: - OpenRouter Errors

enum OpenRouterError: LocalizedError {
    case missingApiKey
    case invalidApiKey
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int, message: String)
    case monthlyLimitReached(limitFormatted: String)
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .missingApiKey:
            return "Configure sua chave de API do OpenRouter (sk-or-v1-...) em Configurações para conversar com os agentes."
        case .invalidApiKey:
            return "Chave de API inválida ou revogada pelo OpenRouter. Verifique sua chave em Configurações."
        case .invalidURL:
            return "URL do serviço OpenRouter inválida."
        case .invalidResponse:
            return "Resposta inesperada do servidor OpenRouter."
        case .httpError(let code, let message):
            if code == 401 {
                return "Chave de API não autorizada (401). Verifique sua chave sk-or-v1-... em Configurações."
            } else if code == 402 {
                return "Saldo insuficiente na sua conta OpenRouter (402). Adicione créditos ou escolha um modelo com tag Grátis."
            } else if code == 429 {
                return "Muitas requisições no momento (429). Aguarde alguns segundos ou troque para outro modelo."
            }
            return "Erro \(code) do OpenRouter: \(message)"
        case .monthlyLimitReached(let limit):
            return "Você atingiu seu limite mensal configurado de \(limit). Aumente ou desative o limite em Configurações."
        case .networkError(let msg):
            return "Falha de conexão com o OpenRouter: \(msg)"
        }
    }
}

// MARK: - OpenRouter DTOs

struct OpenRouterKeyValidationResult: Sendable {
    let latencyMs: Int
    let label: String?
    let usageUSD: Double?
    let limitUSD: Double?
    let isFreeTier: Bool
}

struct OpenRouterUsageSnapshot: Sendable {
    let promptTokens: Int
    let completionTokens: Int
    let costUSD: Double?
}

enum OpenRouterStreamEvent: Sendable {
    case reasoningDelta(String)
    case contentDelta(String)
    case usage(OpenRouterUsageSnapshot)
}

struct OpenRouterChatPayloadMessage: Encodable, Sendable {
    let role: String
    let content: String
}

// MARK: - OpenRouter API Client

final class OpenRouterService: Sendable {
    static let shared = OpenRouterService()

    private let baseURL = "https://openrouter.ai/api/v1"
    private let referer = "https://github.com/dudulipa/openbots"
    private let appTitle = "OpenBots iOS"

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 300
        self.session = URLSession(configuration: config)
    }

    // MARK: - Validate API Key

    func validateApiKey(_ apiKey: String) async throws -> OpenRouterKeyValidationResult {
        let cleaned = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw OpenRouterError.missingApiKey
        }
        guard let url = URL(string: "\(baseURL)/key") else {
            throw OpenRouterError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        applyHeaders(to: &request, apiKey: cleaned)

        let start = Date()
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw OpenRouterError.networkError(error.localizedDescription)
        }
        let latencyMs = max(1, Int(Date().timeIntervalSince(start) * 1000))

        guard let http = response as? HTTPURLResponse else {
            throw OpenRouterError.invalidResponse
        }

        if http.statusCode == 401 || http.statusCode == 403 {
            throw OpenRouterError.invalidApiKey
        }
        guard (200..<300).contains(http.statusCode) else {
            let msg = parseErrorMessage(from: data) ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw OpenRouterError.httpError(statusCode: http.statusCode, message: msg)
        }

        struct KeyEnvelope: Decodable {
            struct KeyInfo: Decodable {
                let label: String?
                let usage: Double?
                let limit: Double?
                let is_free_tier: Bool?
            }
            let data: KeyInfo?
        }

        let decoded = try? JSONDecoder().decode(KeyEnvelope.self, from: data)
        return OpenRouterKeyValidationResult(
            latencyMs: latencyMs,
            label: decoded?.data?.label,
            usageUSD: decoded?.data?.usage,
            limitUSD: decoded?.data?.limit,
            isFreeTier: decoded?.data?.is_free_tier ?? false
        )
    }

    // MARK: - Fetch Live Models Catalog

    func fetchModels(apiKey: String?, favoriteIds: Set<String>) async throws -> [OpenRouterModel] {
        guard let url = URL(string: "\(baseURL)/models") else {
            throw OpenRouterError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        if let key = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty {
            applyHeaders(to: &request, apiKey: key)
        } else {
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue(referer, forHTTPHeaderField: "HTTP-Referer")
            request.setValue(appTitle, forHTTPHeaderField: "X-Title")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw OpenRouterError.networkError(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw OpenRouterError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let msg = parseErrorMessage(from: data) ?? "Erro ao listar modelos"
            throw OpenRouterError.httpError(statusCode: http.statusCode, message: msg)
        }

        struct ModelsEnvelope: Decodable {
            struct Pricing: Decodable {
                let prompt: String?
                let completion: String?
            }
            struct Architecture: Decodable {
                let modality: String?
            }
            struct RawModel: Decodable {
                let id: String
                let name: String?
                let description: String?
                let context_length: Int?
                let pricing: Pricing?
                let architecture: Architecture?
            }
            let data: [RawModel]
        }

        let decoded = try JSONDecoder().decode(ModelsEnvelope.self, from: data)
        let curatedPriority: [String: Int] = [
            "deepseek/deepseek-r1": 1,
            "deepseek/deepseek-r1:free": 2,
            "deepseek/deepseek-chat-v3-0324": 3,
            "deepseek/deepseek-chat": 4,
            "meta-llama/llama-3.3-70b-instruct": 5,
            "meta-llama/llama-3.3-70b-instruct:free": 6,
            "qwen/qwen-2.5-coder-32b-instruct": 7,
            "qwen/qwq-32b": 8,
            "qwen/qwq-32b:free": 9,
            "google/gemini-2.5-pro": 10,
            "google/gemini-2.5-flash": 11,
            "google/gemma-3-27b-it:free": 12,
            "anthropic/claude-3.7-sonnet": 13,
            "anthropic/claude-sonnet-4": 14,
            "openai/gpt-4o-mini": 15,
            "mistralai/mistral-large-2411": 16
        ]

        let mapped: [OpenRouterModel] = decoded.data.compactMap { raw in
            let id = raw.id
            let lower = id.lowercased()
            let promptPricePerToken = Double(raw.pricing?.prompt ?? "") ?? -1
            let completionPricePerToken = Double(raw.pricing?.completion ?? "") ?? -1
            let isFree = lower.hasSuffix(":free") || (promptPricePerToken == 0 && completionPricePerToken == 0)

            let priceLabel: String
            let promptPerM: Double
            let completionPerM: Double
            if isFree {
                priceLabel = "Grátis"
                promptPerM = 0
                completionPerM = 0
            } else if promptPricePerToken > 0 {
                promptPerM = promptPricePerToken * 1_000_000
                completionPerM = max(0, completionPricePerToken) * 1_000_000
                let formatted = String(format: "%.2f", promptPerM).replacingOccurrences(of: ".", with: ",")
                priceLabel = "US$ \(formatted) / 1M"
            } else {
                promptPerM = 0.50
                completionPerM = 1.50
                priceLabel = "Variável"
            }

            let providerSlug = id.split(separator: "/").first.map(String.init) ?? "OpenRouter"
            let providerName = prettyProviderName(providerSlug)

            let rawName = raw.name ?? id
            let cleanName = rawName.components(separatedBy: ": ").last ?? rawName

            var tags: [ModelTag] = []
            if lower.contains("r1") || lower.contains("qwq") || lower.contains("thinking") || lower.contains("reason") || lower.contains("/o1") || lower.contains("/o3") || lower.contains("o4-mini") {
                tags.append(.reasoning)
            }
            if lower.contains("coder") || lower.contains("code") || lower.contains("deepseek") || lower.contains("sonnet") {
                tags.append(.code)
            }
            if lower.contains("flash") || lower.contains("mini") || lower.contains("haiku") || lower.contains("70b") || lower.contains("8b") || lower.contains("fast") {
                tags.append(.fast)
            }
            if let mod = raw.architecture?.modality?.lowercased(), mod.contains("image") {
                tags.append(.vision)
            }
            if isFree {
                tags.append(.free)
            }
            if tags.isEmpty {
                tags.append(.fast)
            }

            let contextText = formatContextWindow(raw.context_length ?? 128_000)
            let summary = (raw.description ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let shortSummary = summary.isEmpty
                ? "Modelo \(providerName) disponível via OpenRouter."
                : String(summary.prefix(135))

            let (symbol, hex) = badgeAppearance(for: lower, isFree: isFree)

            return OpenRouterModel(
                id: id,
                name: cleanName,
                provider: providerName,
                contextWindow: contextText,
                pricePerMillion: priceLabel,
                isFree: isFree,
                tags: Array(tags.prefix(3)),
                summary: shortSummary,
                badgeSymbol: symbol,
                accentHex: hex,
                isFavorite: favoriteIds.contains(id),
                promptPricePerMillionUSD: promptPerM,
                completionPricePerMillionUSD: completionPerM
            )
        }

        // Keep favorites and curated popular models at the top, plus top free/popular entries (up to 60 for snappy UI)
        let sorted = mapped.sorted { lhs, rhs in
            if lhs.isFavorite != rhs.isFavorite {
                return lhs.isFavorite && !rhs.isFavorite
            }
            let p1 = curatedPriority[lhs.id] ?? 999
            let p2 = curatedPriority[rhs.id] ?? 999
            if p1 != p2 { return p1 < p2 }
            if lhs.isFree != rhs.isFree { return lhs.isFree && !rhs.isFree }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }

        return Array(sorted.prefix(60))
    }

    // MARK: - Streaming Chat Completion (SSE)

    func streamChatCompletion(
        apiKey: String,
        modelId: String,
        messages: [OpenRouterChatPayloadMessage],
        temperature: Double
    ) -> AsyncThrowingStream<OpenRouterStreamEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let cleaned = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !cleaned.isEmpty else {
                        throw OpenRouterError.missingApiKey
                    }
                    guard let url = URL(string: "\(baseURL)/chat/completions") else {
                        throw OpenRouterError.invalidURL
                    }

                    struct RequestBody: Encodable {
                        let model: String
                        let messages: [OpenRouterChatPayloadMessage]
                        let temperature: Double
                        let stream: Bool
                        let include_reasoning: Bool
                        let stream_options: StreamOptions

                        struct StreamOptions: Encodable {
                            let include_usage: Bool
                        }
                    }

                    let payload = RequestBody(
                        model: modelId,
                        messages: messages,
                        temperature: temperature,
                        stream: true,
                        include_reasoning: true,
                        stream_options: .init(include_usage: true)
                    )

                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    applyHeaders(to: &request, apiKey: cleaned)
                    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    request.httpBody = try JSONEncoder().encode(payload)

                    let (bytes, response) = try await session.bytes(for: request)
                    guard let http = response as? HTTPURLResponse else {
                        throw OpenRouterError.invalidResponse
                    }

                    if !(200..<300).contains(http.statusCode) {
                        var errorBytes = Data()
                        for try await byte in bytes {
                            errorBytes.append(byte)
                            if errorBytes.count > 4096 { break }
                        }
                        if http.statusCode == 401 {
                            throw OpenRouterError.invalidApiKey
                        }
                        let msg = parseErrorMessage(from: errorBytes)
                            ?? String(data: errorBytes, encoding: .utf8)
                            ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
                        throw OpenRouterError.httpError(statusCode: http.statusCode, message: msg)
                    }

                    var thinkTagParser = ThinkTagStreamParser()

                    for try await rawLine in bytes.lines {
                        if Task.isCancelled { break }
                        let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard line.hasPrefix("data:") else { continue }
                        let jsonPart = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                        if jsonPart == "[DONE]" { break }
                        guard let chunkData = jsonPart.data(using: .utf8) else { continue }

                        if let chunk = try? JSONDecoder().decode(StreamChunk.self, from: chunkData) {
                            if let apiError = chunk.error?.message, !apiError.isEmpty {
                                throw OpenRouterError.httpError(statusCode: 500, message: apiError)
                            }

                            if let choice = chunk.choices?.first, let delta = choice.delta {
                                // Native reasoning fields (OpenRouter / DeepSeek R1 / Qwen QwQ / Claude)
                                if let r = delta.reasoning ?? delta.reasoning_content, !r.isEmpty {
                                    continuation.yield(.reasoningDelta(r))
                                }

                                if let content = delta.content, !content.isEmpty {
                                    let parsed = thinkTagParser.feed(content)
                                    if !parsed.reasoning.isEmpty {
                                        continuation.yield(.reasoningDelta(parsed.reasoning))
                                    }
                                    if !parsed.content.isEmpty {
                                        continuation.yield(.contentDelta(parsed.content))
                                    }
                                }
                            }

                            if let usage = chunk.usage {
                                continuation.yield(.usage(OpenRouterUsageSnapshot(
                                    promptTokens: usage.prompt_tokens ?? 0,
                                    completionTokens: usage.completion_tokens ?? 0,
                                    costUSD: usage.cost
                                )))
                            }
                        }
                    }

                    let trailing = thinkTagParser.flush()
                    if !trailing.reasoning.isEmpty {
                        continuation.yield(.reasoningDelta(trailing.reasoning))
                    }
                    if !trailing.content.isEmpty {
                        continuation.yield(.contentDelta(trailing.content))
                    }

                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish()
                } catch let err as OpenRouterError {
                    continuation.finish(throwing: err)
                } catch {
                    continuation.finish(throwing: OpenRouterError.networkError(error.localizedDescription))
                }
            }

            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    // MARK: - Private Helpers

    private func applyHeaders(to request: inout URLRequest, apiKey: String) {
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(referer, forHTTPHeaderField: "HTTP-Referer")
        request.setValue(appTitle, forHTTPHeaderField: "X-Title")
    }

    private func parseErrorMessage(from data: Data) -> String? {
        struct ErrorEnvelope: Decodable {
            struct Inner: Decodable {
                let message: String?
            }
            let error: Inner?
            let message: String?
        }
        if let decoded = try? JSONDecoder().decode(ErrorEnvelope.self, from: data) {
            return decoded.error?.message ?? decoded.message
        }
        return nil
    }

    private func prettyProviderName(_ slug: String) -> String {
        switch slug.lowercased() {
        case "deepseek": return "DeepSeek"
        case "meta-llama": return "Meta"
        case "qwen": return "Alibaba Qwen"
        case "mistralai": return "Mistral AI"
        case "google": return "Google"
        case "anthropic": return "Anthropic"
        case "openai": return "OpenAI"
        case "x-ai": return "xAI"
        case "cohere": return "Cohere"
        default: return slug.capitalized
        }
    }

    private func formatContextWindow(_ tokens: Int) -> String {
        if tokens >= 1_000_000 {
            let m = Double(tokens) / 1_000_000.0
            return m == floor(m) ? "\(Int(m))M" : String(format: "%.1fM", m)
        } else if tokens >= 1_000 {
            return "\(tokens / 1_000)K"
        }
        return "\(tokens)"
    }

    private func badgeAppearance(for lowerId: String, isFree: Bool) -> (String, UInt) {
        if lowerId.contains("deepseek") { return ("brain.head.profile", 0x32C49A) }
        if lowerId.contains("llama") { return ("bolt.fill", 0x38BDF8) }
        if lowerId.contains("qwen") { return ("chevron.left.forwardslash.chevron.right", 0x8F62F7) }
        if lowerId.contains("mistral") { return ("wind", 0xF0B829) }
        if lowerId.contains("google") || lowerId.contains("gemma") || lowerId.contains("gemini") { return ("diamond.fill", 0x3B82F6) }
        if lowerId.contains("claude") || lowerId.contains("anthropic") { return ("sparkles", 0xEC8422) }
        if lowerId.contains("openai") || lowerId.contains("gpt") { return ("cpu", 0x34D399) }
        if isFree { return ("sparkles", 0x4ADE80) }
        return ("cpu", 0xA78BFA)
    }
}

// MARK: - SSE Chunk Decoding

private struct StreamChunk: Decodable {
    struct Choice: Decodable {
        struct Delta: Decodable {
            let content: String?
            let reasoning: String?
            let reasoning_content: String?
        }
        let delta: Delta?
    }
    struct Usage: Decodable {
        let prompt_tokens: Int?
        let completion_tokens: Int?
        let cost: Double?
    }
    struct APIError: Decodable {
        let message: String?
    }

    let choices: [Choice]?
    let usage: Usage?
    let error: APIError?
}

// MARK: - Inline <think>...</think> Parser for Reasoning Models

private struct ThinkTagStreamParser {
    private var isInsideThink = false
    private var buffer = ""

    mutating func feed(_ chunk: String) -> (reasoning: String, content: String) {
        buffer += chunk
        var reasoningOut = ""
        var contentOut = ""

        while !buffer.isEmpty {
            if isInsideThink {
                if let endRange = buffer.range(of: "</think>") {
                    reasoningOut += String(buffer[..<endRange.lowerBound])
                    buffer = String(buffer[endRange.upperBound...])
                    isInsideThink = false
                } else {
                    // Hold last 8 chars in case "</think>" spans chunks
                    let safeCount = max(0, buffer.count - 8)
                    if safeCount > 0 {
                        let idx = buffer.index(buffer.startIndex, offsetBy: safeCount)
                        reasoningOut += String(buffer[..<idx])
                        buffer = String(buffer[idx...])
                    }
                    break
                }
            } else {
                if let startRange = buffer.range(of: "<think>") {
                    contentOut += String(buffer[..<startRange.lowerBound])
                    buffer = String(buffer[startRange.upperBound...])
                    isInsideThink = true
                } else {
                    // Hold last 7 chars in case "<think>" spans chunks
                    let safeCount = max(0, buffer.count - 7)
                    if safeCount > 0 {
                        let idx = buffer.index(buffer.startIndex, offsetBy: safeCount)
                        contentOut += String(buffer[..<idx])
                        buffer = String(buffer[idx...])
                    }
                    break
                }
            }
        }
        return (reasoningOut, contentOut)
    }

    mutating func flush() -> (reasoning: String, content: String) {
        let rest = buffer
        buffer = ""
        return isInsideThink ? (rest, "") : ("", rest)
    }
}
