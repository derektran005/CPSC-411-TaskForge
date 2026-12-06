
import Foundation

struct Player: Identifiable, Equatable {

    // Firebase user ID
    var id: String

    var username: String
    var points: Int
    var level: Int
    var isCurrentUser: Bool

    init(
        id: String = UUID().uuidString,
        username: String,
        points: Int,
        level: Int,
        isCurrentUser: Bool = false
    ) {
        self.id = id
        self.username = username
        self.points = points
        self.level = level
        self.isCurrentUser = isCurrentUser
    }
}
