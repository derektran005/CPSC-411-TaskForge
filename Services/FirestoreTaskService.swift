
import Foundation
import FirebaseFirestore

final class FirestoreTaskService {

    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?

    // MARK: - Listen for Task Changes

    func startListening(
        for userID: String,
        onUpdate: @escaping ([AppTask]) -> Void,
        onError: @escaping (Error) -> Void
    ) {

        stopListening()

        listener = db.collection("users")
            .document(userID)
            .collection("tasks")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in

                // Handle Firestore errors.
                if let error {
                    DispatchQueue.main.async {
                        onError(error)
                    }
                    return
                }

                guard let documents = snapshot?.documents else {
                    DispatchQueue.main.async {
                        onUpdate([])
                    }
                    return
                }

                // Convert Firestore documents into AppTask objects.
                let tasks = documents.compactMap { document -> AppTask? in

                    let data = document.data()

                    guard
                        let title = data["title"] as? String,
                        let details = data["details"] as? String,
                        let priorityString = data["priority"] as? String,
                        let priority = TaskPriority(
                            rawValue: priorityString
                        ),
                        let isCompleted = data["isCompleted"] as? Bool,
                        let id = UUID(uuidString: document.documentID)
                    else {
                        return nil
                    }

                    // Retrieve optional due date.
                    let dueDate: Date?

                    if let timestamp = data["dueDate"] as? Timestamp {
                        dueDate = timestamp.dateValue()
                    } else {
                        dueDate = nil
                    }

                    // Retrieve Google Calendar event reference.
                    let googleEventID =
                        data["googleCalendarEventID"] as? String

                    return AppTask(
                        id: id,
                        title: title,
                        details: details,
                        dueDate: dueDate,
                        priority: priority,
                        isCompleted: isCompleted,
                        googleCalendarEventID: googleEventID
                    )
                }

                DispatchQueue.main.async {
                    onUpdate(tasks)
                }
            }
    }

    // MARK: - Add Task

    func addTask(
        _ task: AppTask,
        userID: String
    ) async throws {

        let document = db.collection("users")
            .document(userID)
            .collection("tasks")
            .document(task.id.uuidString)

        var data = makeTaskData(task)

        // Record when the task was created.
        data["createdAt"] = FieldValue.serverTimestamp()

        try await document.setData(data)
    }

    // MARK: - Update Task

    func updateTask(
        _ task: AppTask,
        userID: String
    ) async throws {

        let document = db.collection("users")
            .document(userID)
            .collection("tasks")
            .document(task.id.uuidString)

        // Merge updates so createdAt remains unchanged.
        try await document.setData(
            makeTaskData(task),
            merge: true
        )
    }

    // MARK: - Delete Task

    func deleteTask(
        id: UUID,
        userID: String
    ) async throws {

        try await db.collection("users")
            .document(userID)
            .collection("tasks")
            .document(id.uuidString)
            .delete()
    }

    // MARK: - Stop Listening

    func stopListening() {

        listener?.remove()
        listener = nil
    }

    // MARK: - Convert Task to Firestore Data

    private func makeTaskData(
        _ task: AppTask
    ) -> [String: Any] {

        var data: [String: Any] = [

            "title": task.title,

            "details": task.details,

            "priority": task.priority.rawValue,

            "isCompleted": task.isCompleted
        ]

        // Save due date.
        if let dueDate = task.dueDate {

            data["dueDate"] = Timestamp(date: dueDate)

        } else {

            data["dueDate"] = NSNull()
        }

        // Save Google Calendar event ID.
        if let eventID = task.googleCalendarEventID {

            data["googleCalendarEventID"] = eventID

        } else {

            data["googleCalendarEventID"] = NSNull()
        }

        return data
    }
}
