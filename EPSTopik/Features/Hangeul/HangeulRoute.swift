import EPSCore
import SwiftUI

/// Hangeul ekranlariga o'tish manzillari.
///
/// Barcha manzillar NavigationStack'ning ildiz ko'rinishida `hangeulDestinations()` orqali
/// e'lon qilinadi. Push qilingan ekran ichida e'lon qilingan manzillar (`navigationDestination`)
/// va undagi NavigationLink'lar ishonchli ishlamadi: Hangeul darslari ochilmay qolardi.
enum HangeulRoute: Hashable {
    case course
    case lesson(HangeulLesson)
    case quiz(HangeulLesson)
}

extension View {
    /// Hangeul kursi, darsi va mashqi uchun manzillar. NavigationStack ildiziga qo'yiladi.
    func hangeulDestinations() -> some View {
        navigationDestination(for: HangeulRoute.self) { route in
            switch route {
            case .course:
                HangeulCourseView()
            case .lesson(let lesson):
                HangeulLessonView(lesson: lesson)
            case .quiz(let lesson):
                HangeulQuizView(lesson: lesson)
            }
        }
    }
}
