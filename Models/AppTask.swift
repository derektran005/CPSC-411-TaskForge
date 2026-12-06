
import Foundation

enum TaskPriority: String, CaseIterable, Identifiable {
    case easy
    case medium
    case hard

    var id: String { rawValue }

    var reward: Int {
        switch self {
        case .easy: return 10
        case .medium: return 25
        case .hard: return 50
        }
    }
}

struct AppTask: Identifiable, Equatable {

    var id: UUID
    var title: String
    var details: String
    var dueDate: Date?
    var priority: TaskPriority
    var isCompleted: Bool

    // Links this TaskForge task to its Google Calendar event.
    var googleCalendarEventID: String?

    var reward: Int {
        priority.reward
    }

    init(
        id: UUID = UUID(),
        title: String,
        details: String = "",
        dueDate: Date? = nil,
        priority: TaskPriority = .medium,
        isCompleted: Bool = false,
        googleCalendarEventID: String? = nil
    ) {
        self.id = id
        self.title = title
        self.details = details
        self.dueDate = dueDate
        self.priority = priority
        self.isCompleted = isCompleted
        self.googleCalendarEventID = googleCalendarEventID
    }
}
