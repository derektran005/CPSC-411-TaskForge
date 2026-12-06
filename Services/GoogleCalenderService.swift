
import Foundation
import Observation
import GoogleSignIn
import UIKit

// MARK: - Calendar Event Models

struct GoogleCalendarEvent: Decodable, Identifiable {
    let id: String
    let summary: String?
    let description: String?
    let start: CalendarEventDate?
    let end: CalendarEventDate?

    var displayTitle: String {
        summary ?? "Untitled Event"
    }

    var displayDate: String {
        start?.dateTime ?? start?.date ?? "Date unavailable"
    }
}

struct CalendarEventDate: Decodable {
    let dateTime: String?
    let date: String?
}

private struct CalendarEventsResponse: Decodable {
    let items: [GoogleCalendarEvent]?
}

// MARK: - Google Calendar Service

@MainActor
@Observable
final class GoogleCalendarService {

    // Shared instance used by TaskForgeStore and CalendarSyncView.
    static let shared = GoogleCalendarService()

    private let calendarScope =
        "https://www.googleapis.com/auth/calendar.events.owned"

    private var googleUser: GIDGoogleUser?

    var isConnected = false
    var accountEmail = ""
    var events: [GoogleCalendarEvent] = []

    var isLoading = false
    var errorMessage: String?

    // MARK: - Connect Google Account

    func connect() async {

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let presenter = try presentingViewController()

            let result = try await GIDSignIn.sharedInstance.signIn(
                withPresenting: presenter,
                hint: nil,
                additionalScopes: [calendarScope]
            )

            googleUser = result.user

            guard result.user.grantedScopes?.contains(calendarScope) == true else {
                throw calendarError(
                    "Google Calendar permission was not granted."
                )
            }

            accountEmail = result.user.profile?.email ?? ""
            isConnected = true

            try await loadUpcomingEvents()

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Restore Previous Connection

    func restoreConnection() async {

        guard GIDSignIn.sharedInstance.hasPreviousSignIn() else {
            return
        }

        do {
            let user = try await GIDSignIn.sharedInstance
                .restorePreviousSignIn()

            googleUser = user
            accountEmail = user.profile?.email ?? ""

            isConnected =
                user.grantedScopes?.contains(calendarScope) == true

        } catch {
            isConnected = false
            googleUser = nil
        }
    }

    // MARK: - Load Upcoming Events

    func loadUpcomingEvents() async throws {

        let token = try await validAccessToken()

        let now = Date()

        let futureDate = Calendar.current.date(
            byAdding: .day,
            value: 30,
            to: now
        ) ?? now

        var components = URLComponents(
            string: "https://www.googleapis.com/calendar/v3/calendars/primary/events"
        )!

        let formatter = ISO8601DateFormatter()

        components.queryItems = [
            URLQueryItem(
                name: "timeMin",
                value: formatter.string(from: now)
            ),
            URLQueryItem(
                name: "timeMax",
                value: formatter.string(from: futureDate)
            ),
            URLQueryItem(name: "singleEvents", value: "true"),
            URLQueryItem(name: "orderBy", value: "startTime"),
            URLQueryItem(name: "maxResults", value: "100")
        ]

        guard let url = components.url else {
            throw calendarError("Invalid Calendar URL.")
        }

        let response = try await performCalendarRequest(
            url: url,
            method: "GET",
            token: token,
            body: nil
        )

        try checkCalendarResponse(response)

        let decoded = try JSONDecoder().decode(
            CalendarEventsResponse.self,
            from: response.data
        )

        events = decoded.items ?? []
    }

    // MARK: - Synchronize TaskForge Task

    func syncTask(_ task: AppTask) async throws -> String? {

        // Remove an existing event if the task no longer has a date.
        guard let dueDate = task.dueDate else {

            if let eventID = task.googleCalendarEventID {
                try await deleteCalendarEvent(eventID: eventID)
            }

            return nil
        }

        let token = try await validAccessToken()

        // Reuse the same event ID to avoid duplicates.
        let eventID = task.googleCalendarEventID
            ?? Self.makeCalendarEventID(task.id)

        guard let endDate = Calendar.current.date(
            byAdding: .day,
            value: 1,
            to: dueDate
        ) else {
            throw calendarError("Could not calculate the event end date.")
        }

        let eventDescription = """
        \(task.details)

        TaskForge Priority: \(task.priority.rawValue.capitalized)
        Status: \(task.isCompleted ? "Completed" : "Pending")
        """

        let eventBody: [String: Any] = [
            "id": eventID,
            "summary": task.title,
            "description": eventDescription,
            "start": [
                "date": calendarDateString(dueDate)
            ],
            "end": [
                "date": calendarDateString(endDate)
            ],
            "extendedProperties": [
                "private": [
                    "taskForgeTaskID": task.id.uuidString
                ]
            ]
        ]

        let collectionURL = URL(
            string: "https://www.googleapis.com/calendar/v3/calendars/primary/events"
        )!

        let eventURL = collectionURL
            .appendingPathComponent(eventID)

        if task.googleCalendarEventID != nil {

            // Update an existing event.
            var updateBody = eventBody
            updateBody.removeValue(forKey: "id")

            let updateResponse = try await performCalendarRequest(
                url: eventURL,
                method: "PATCH",
                token: token,
                body: updateBody
            )

            if updateResponse.statusCode == 404 {

                // Event was deleted manually. Re-create it.
                try await createOrReplaceEvent(
                    collectionURL: collectionURL,
                    eventURL: eventURL,
                    eventBody: eventBody,
                    token: token
                )

            } else {
                try checkCalendarResponse(updateResponse)
            }

        } else {

            // Create a new event.
            try await createOrReplaceEvent(
                collectionURL: collectionURL,
                eventURL: eventURL,
                eventBody: eventBody,
                token: token
            )
        }

        return eventID
    }

    // MARK: - Create or Replace Event

    private func createOrReplaceEvent(
        collectionURL: URL,
        eventURL: URL,
        eventBody: [String: Any],
        token: String
    ) async throws {

        let createResponse = try await performCalendarRequest(
            url: collectionURL,
            method: "POST",
            token: token,
            body: eventBody
        )

        // Event already exists. Update instead of duplicating.
        if createResponse.statusCode == 409 {

            var updateBody = eventBody
            updateBody.removeValue(forKey: "id")

            let updateResponse = try await performCalendarRequest(
                url: eventURL,
                method: "PATCH",
                token: token,
                body: updateBody
            )

            try checkCalendarResponse(updateResponse)

        } else {

            try checkCalendarResponse(createResponse)
        }
    }

    // MARK: - Delete Calendar Event

    func deleteCalendarEvent(eventID: String) async throws {

        let token = try await validAccessToken()

        let url = URL(
            string: "https://www.googleapis.com/calendar/v3/calendars/primary/events/\(eventID)"
        )!

        let response = try await performCalendarRequest(
            url: url,
            method: "DELETE",
            token: token,
            body: nil
        )

        // A 404 means the event is already deleted.
        if response.statusCode != 404 {
            try checkCalendarResponse(response)
        }
    }

    // MARK: - API Request Helper

    private func performCalendarRequest(
        url: URL,
        method: String,
        token: String,
        body: [String: Any]?
    ) async throws -> (statusCode: Int, data: Data) {

        var request = URLRequest(url: url)

        request.httpMethod = method

        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        if let body {
            request.httpBody = try JSONSerialization.data(
                withJSONObject: body
            )
        }

        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        guard let httpResponse = response as? HTTPURLResponse else {
            throw calendarError("Invalid Google Calendar response.")
        }

        return (
            httpResponse.statusCode,
            data
        )
    }

    // MARK: - Validate API Response

    private func checkCalendarResponse(
        _ response: (statusCode: Int, data: Data)
    ) throws {

        guard (200...299).contains(response.statusCode) else {

            let message = String(
                data: response.data,
                encoding: .utf8
            ) ?? "Unknown Calendar API error."

            throw calendarError(
                "Google Calendar error (\(response.statusCode)): \(message)"
            )
        }
    }

    // MARK: - Refresh Access Token

    private func validAccessToken() async throws -> String {

        var currentUser = googleUser
            ?? GIDSignIn.sharedInstance.currentUser

        if currentUser == nil,
           GIDSignIn.sharedInstance.hasPreviousSignIn() {

            currentUser = try await GIDSignIn.sharedInstance
                .restorePreviousSignIn()
        }

        guard let currentUser else {
            throw calendarError("Connect your Google account first.")
        }

        guard currentUser.grantedScopes?.contains(calendarScope) == true else {
            throw calendarError(
                "Google Calendar permission is missing. Please reconnect."
            )
        }

        let refreshedUser = try await currentUser.refreshTokensIfNeeded()

        googleUser = refreshedUser

        return refreshedUser.accessToken.tokenString
    }

    // MARK: - Disconnect

    func disconnect() {

        GIDSignIn.sharedInstance.signOut()

        googleUser = nil
        isConnected = false
        accountEmail = ""
        events = []
        errorMessage = nil
    }

    // MARK: - Presenting View Controller

    private func presentingViewController() throws -> UIViewController {

        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }

        guard let scene = scenes.first(
            where: { $0.activationState == .foregroundActive }
        ),
        let root = scene.windows.first(
            where: { $0.isKeyWindow }
        )?.rootViewController else {

            throw calendarError(
                "Could not find an active iPhone window."
            )
        }

        var current = root

        while let presented = current.presentedViewController {
            current = presented
        }

        return current
    }

    // MARK: - Stable Event ID

    private static func makeCalendarEventID(_ taskID: UUID) -> String {

        "tf" + taskID.uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
    }

    // MARK: - Calendar Date Formatting

    private func calendarDateString(_ date: Date) -> String {

        let formatter = DateFormatter()

        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        return formatter.string(from: date)
    }

    // MARK: - Error Helper

    private func calendarError(_ message: String) -> NSError {

        NSError(
            domain: "TaskForge.GoogleCalendar",
            code: 1,
            userInfo: [
                NSLocalizedDescriptionKey: message
            ]
        )
    }
}
