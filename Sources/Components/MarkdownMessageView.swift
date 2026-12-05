import SwiftUI
import UIKit

/// Native SwiftUI Markdown & Fenced Code Block renderer inspired by OpenBot's `chat-markdown.tsx`.
struct MarkdownMessageView: View {
    let text: String
    let foregroundColor: Color
    let accentColor: Color

    var body: some View {
        let blocks = parseBlocks(text)
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .paragraph(let content):
                    inlineMarkdownText(content)
                case .code(let language, let code):
                    CodeBlockCard(language: language, code: code, accentColor: accentColor)
                }
            }
        }
    }

    @ViewBuilder
    private func inlineMarkdownText(_ raw: String) -> some View {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        if let attributed = try? AttributedString(markdown: raw, options: options) {
            Text(attributed)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(foregroundColor)
                .tint(accentColor)
                .lineSpacing(3.5)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text(raw)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(foregroundColor)
                .lineSpacing(3.5)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private enum MarkdownBlock {
        case paragraph(String)
        case code(language: String, code: String)
    }

    private func parseBlocks(_ source: String) -> [MarkdownBlock] {
        var result: [MarkdownBlock] = []
        let lines = source.components(separatedBy: "\n")
        var currentParagraph: [String] = []
        var inCodeBlock = false
        var codeLang = ""
        var codeLines: [String] = []

        func flushParagraph() {
            let joined = currentParagraph.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if !joined.isEmpty {
                result.append(.paragraph(joined))
            }
            currentParagraph = []
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                if inCodeBlock {
                    result.append(.code(language: codeLang, code: codeLines.joined(separator: "\n")))
                    inCodeBlock = false
                    codeLang = ""
                    codeLines = []
                } else {
                    flushParagraph()
                    inCodeBlock = true
                    codeLang = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                }
            } else if inCodeBlock {
                codeLines.append(line)
            } else {
                currentParagraph.append(line)
            }
        }

        if inCodeBlock {
            result.append(.code(language: codeLang, code: codeLines.joined(separator: "\n")))
        } else {
            flushParagraph()
        }

        if result.isEmpty {
            return [.paragraph(source)]
        }
        return result
    }
}

private struct CodeBlockCard: View {
    let language: String
    let code: String
    let accentColor: Color
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language.isEmpty ? "código" : language.lowercased())
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(AppTheme.textSecondary)

                Spacer()

                Button {
                    UIPasteboard.general.string = code
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        copied = false
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 11, weight: .semibold))
                        Text(copied ? "Copiado" : "Copiar")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(copied ? accentColor : AppTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.05))

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(Color(hex: 0xE6E6EA))
                    .padding(12)
                    .textSelection(.enabled)
            }
        }
        .background(Color(hex: 0x0E0E10))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppTheme.strongBorder, lineWidth: 0.7)
        )
    }
}
