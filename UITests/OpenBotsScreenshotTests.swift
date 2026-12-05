import XCTest

final class OpenBotsScreenshotTests: XCTestCase {
    private var app: XCUIApplication!
    private var outputDirectory: URL!

    override func setUpWithError() throws {
        continueAfterFailure = false

        let envPath = ProcessInfo.processInfo.environment["SCREENSHOT_OUTPUT_DIR"]
            ?? "/tmp/openbots_screenshots"
        outputDirectory = URL(fileURLWithPath: envPath, isDirectory: true)
        try? FileManager.default.createDirectory(
            at: outputDirectory,
            withIntermediateDirectories: true
        )

        app = XCUIApplication()
        app.launchArguments += ["-AppleInterfaceStyle", "Dark", "-UITesting"]
        app.launch()
    }

    func testCaptureAllDesignScreens() throws {
        // 1. Tela Principal (Lista de Agentes & Grupos)
        let sidebarButton = element("sidebar_open_button")
        XCTAssertTrue(waitForHittable(sidebarButton, timeout: 25), "Botão do menu lateral não apareceu")
        settleUI(0.9)
        captureScreenshot(named: "01_lista_agentes")

        // 2. Criador / Editor de Agente (Sheet Modal)
        let addAgentButton = element("add_agent_button")
        XCTAssertTrue(waitForHittable(addAgentButton, timeout: 20), "Botão '+' de novo agente não encontrado")
        addAgentButton.tap()

        let editorCloseButton = element("editor_close_button")
        XCTAssertTrue(waitForHittable(editorCloseButton, timeout: 20), "Sheet Criar Agente não abriu")
        settleUI(0.85)
        captureScreenshot(named: "03_criar_agente")

        editorCloseButton.tap()
        settleUI(0.8)

        // 3. Tela de Chat (Guru) com bloco de pensamento expandido
        let guruRow = element("agent_row_guru")
        XCTAssertTrue(waitForHittable(guruRow, timeout: 20), "Linha do agente Guru não encontrada")
        guruRow.tap()

        let reasoningToggle = element("chat_reasoning_toggle_1")
        XCTAssertTrue(waitForHittable(reasoningToggle, timeout: 20), "Bloco de raciocínio não apareceu no chat")
        settleUI(0.55)
        reasoningToggle.tap()
        settleUI(0.75)
        captureScreenshot(named: "04_chat_com_pensamento")

        // Volta para a tela inicial
        let backButton = element("chat_back_button")
        XCTAssertTrue(waitForHittable(backButton, timeout: 20), "Botão voltar do chat não encontrado")
        backButton.tap()
        settleUI(0.8)

        // 4. Menu Lateral (Drawer deslizante)
        XCTAssertTrue(waitForHittable(sidebarButton, timeout: 20), "Botão sidebar não apareceu ao voltar")
        sidebarButton.tap()

        let settingsGear = element("sidebar_settings_button")
        XCTAssertTrue(waitForHittable(settingsGear, timeout: 20), "Menu lateral não abriu")
        settleUI(0.75)
        captureScreenshot(named: "02_menu_lateral")

        // 5. Tela de Configurações & OpenRouter (via engrenagem do menu lateral)
        settingsGear.tap()

        let settingsClose = element("settings_close_button")
        XCTAssertTrue(waitForHittable(settingsClose, timeout: 20), "Tela de Configurações OpenRouter não abriu")
        settleUI(0.8)
        captureScreenshot(named: "05_config_openrouter")
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func waitForHittable(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        let predicate = NSPredicate(format: "exists == true AND isHittable == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    private func settleUI(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }

    private func captureScreenshot(named name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let pngData = screenshot.pngRepresentation

        // 1. Direct PNG export to shared directory (fast path for CI)
        let fileURL = outputDirectory.appendingPathComponent("\(name).png")
        try? pngData.write(to: fileURL, options: .atomic)

        // 2. XCTAttachment inside .xcresult (fallback + Xcode visibility)
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
