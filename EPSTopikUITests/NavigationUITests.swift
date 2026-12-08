import XCTest

/// Asosiy navigatsiya yo'llari: har bir ekranga haqiqatan kirib bo'lishini tekshiradi.
final class NavigationUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Onboarding'ni o'tkazib yuborish (UserDefaults argument domeni).
        app.launchArguments += ["-onboarding.completed", "YES"]
        app.launch()
    }

    override func tearDownWithError() throws {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Oxirgi ekran"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func element(_ query: XCUIElementQuery, containing text: String) -> XCUIElement {
        query.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func openTab(_ title: String) {
        let tab = app.tabBars.buttons[title]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "\(title) tabi topilmadi")
        tab.tap()
    }

    private func assertHangeulLessonOpens() {
        XCTAssertTrue(app.navigationBars["Hangeul alifbosi"].waitForExistence(timeout: 5), "Hangeul kursi ochilmadi")
        let firstLesson = app.cells.element(boundBy: 1)
        XCTAssertTrue(firstLesson.waitForExistence(timeout: 5), "Hangeul darsi qatori topilmadi")
        firstLesson.tap()
        XCTAssertTrue(app.buttons["Mashqni boshlash"].waitForExistence(timeout: 5), "Hangeul darsi ochilmadi")
        // Ochilgandan keyin o'zi orqaga qaytib ketmasligi kerak.
        sleep(2)
        XCTAssertTrue(app.buttons["Mashqni boshlash"].exists, "Hangeul darsi ochilib, o'zi yopilib qoldi")
    }

    func testLessonPathOpensFirstLesson() {
        openTab("Darslar")
        let lesson = element(app.buttons, containing: "1-dars")
        XCTAssertTrue(lesson.waitForExistence(timeout: 5), "1-dars tugmasi topilmadi")
        lesson.tap()
        let step = element(app.staticTexts, containing: "Yangi so'zlar")
        XCTAssertTrue(step.waitForExistence(timeout: 5), "1-dars ochilmadi")
        sleep(2)
        XCTAssertTrue(step.exists, "1-dars ochilib, o'zi yopilib qoldi")
    }

    func testLessonPathOpensHangeulLesson() {
        openTab("Darslar")
        let hangeul = element(app.buttons, containing: "Alifbo")
        XCTAssertTrue(hangeul.waitForExistence(timeout: 5), "Alifbo tugmasi topilmadi")
        hangeul.tap()
        assertHangeulLessonOpens()
    }

    func testVocabularyOpensHangeulLesson() {
        openTab("Lug'at")
        let hangeul = element(app.buttons, containing: "Hangeul alifbosi")
        XCTAssertTrue(hangeul.waitForExistence(timeout: 5), "Hangeul qatori topilmadi")
        hangeul.tap()
        assertHangeulLessonOpens()
    }
}
