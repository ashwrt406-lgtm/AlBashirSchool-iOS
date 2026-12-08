import Foundation

enum AppConfig {
    static let appName = "مدرسة البشير الابتدائية"
    static let shortName = "مدرسة البشير"
    static let bundleIdentifier = "iq.edu.albashir.school"

    static let host = "albashir-school.aghay8938.workers.dev"
    static let baseURL = URL(string: "https://albashir-school.aghay8938.workers.dev/")!

    static let allowedHosts: Set<String> = [
        "albashir-school.aghay8938.workers.dev",
        "albashir-school.workers.dev"
    ]

    static let externalAppSchemes: Set<String> = [
        "tel",
        "mailto",
        "sms",
        "facetime",
        "whatsapp",
        "tg"
    ]

    static let externalAppHosts: Set<String> = [
        "t.me",
        "telegram.me",
        "wa.me",
        "api.whatsapp.com",
        "maps.apple.com"
    ]

    static let customUserAgentSuffix = "AlBashirSchool-iOS/1.0.1"

    enum QuickAction: String, CaseIterable {
        case homework = "iq.edu.albashir.school.shortcut.homework"
        case teacherContact = "iq.edu.albashir.school.shortcut.teacher_contact"
        case grades = "iq.edu.albashir.school.shortcut.grades"
        case academicNotifications = "iq.edu.albashir.school.shortcut.academic_notifications"

        var screenQueryValue: String {
            switch self {
            case .homework:
                return "homework"
            case .teacherContact:
                return "teacher_contact"
            case .grades:
                return "grades"
            case .academicNotifications:
                return "academic_notifications"
            }
        }

        var targetURL: URL {
            var components = URLComponents(url: AppConfig.baseURL, resolvingAgainstBaseURL: false)
            components?.queryItems = [URLQueryItem(name: "screen", value: screenQueryValue)]
            return components?.url ?? AppConfig.baseURL
        }
    }
}
