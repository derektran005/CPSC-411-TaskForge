
import SwiftUI
import Observation
import Foundation

@MainActor
@Observable
final class TaskForgeStore {

    private let playerService = FirestorePlayerService()
    private let calendarService = GoogleCalendarService.shared

    var calendarSyncError: String?
    var isLoadingProfile = false
    var profileSyncError: String?

    // MARK: - User Data

    var username = "Player"
    var points = 0

    // 7,820 XP = Level 8 with 820/1,000 XP progress.
    var experience = 0

    var level: Int {
        (experience / 1000) + 1
    }

    var experienceProgress: Double {
        Double(experience % 1000) / 1000.0
    }

    // MARK: - PvP Demo State

    private let demoPlayerID = "taskforge-demo-shadowforge"

    private var demoPlayerPoints = 600

    private var demoPlayer: Player {
        Player(
            id: demoPlayerID,
            username: "ShadowForge",
            points: demoPlayerPoints,
            level: 7
        )
    }

    private var shieldExpiresAt: Date?

    var isShieldActive: Bool {
        guard let shieldExpiresAt else {
            return false
        }

        return Date() < shieldExpiresAt
    }

    var lastDefenseMessage: String?

    // MARK: - Firestore

    private let taskService = FirestoreTaskService()

    private var activeUserID: String?

    var isLoadingTasks = false
    var taskSyncError: String?

    // MARK: - Tasks

    var tasks: [AppTask] = []

    var completedTasks: Int {
        tasks.filter { $0.isCompleted }.count
    }

    var pendingTasks: [AppTask] {
        tasks.filter { !$0.isCompleted }
    }

    // MARK: - Connect to user

    func connectToUser(_ userID: String?) {

        guard activeUserID != userID else {
            return
        }

        taskService.stopListening()
        playerService.stopListening()

        activeUserID = userID

        tasks = []
        players = [demoPlayer]

        taskSyncError = nil
        profileSyncError = nil

        guard let userID else {
            isLoadingTasks = false
            isLoadingProfile = false

            username = "Player"
            points = 0
            experience = 0

            return
        }

        isLoadingTasks = true
        isLoadingProfile = true

        // MARK: - Listen to Tasks

        taskService.startListening(
            for: userID,

            onUpdate: { [weak self] updatedTasks in

                Task { @MainActor [weak self] in
                    guard let self,
                          self.activeUserID == userID else {
                        return
                    }

                    self.tasks = updatedTasks
                    self.isLoadingTasks = false
                    self.taskSyncError = nil
                }
            },

            onError: { [weak self] error in

                Task { @MainActor [weak self] in
                    guard let self else { return }

                    self.isLoadingTasks = false
                    self.taskSyncError = error.localizedDescription
                }
            }
        )

        // MARK: - Listen to Player Profile

        playerService.listenToProfile(
            userID: userID,

            onUpdate: { [weak self] profile in

                Task { @MainActor [weak self] in
                    guard let self,
                          self.activeUserID == userID else {
                        return
                    }

                    self.username = profile.username
                    self.points = profile.points
                    self.experience = profile.experience

                    self.isLoadingProfile = false
                    self.profileSyncError = nil

                    self.updateCurrentPlayer()
                }
            },

            onError: { [weak self] error in

                Task { @MainActor [weak self] in
                    guard let self else { return }

                    self.isLoadingProfile = false
                    self.profileSyncError = error.localizedDescription
                }
            }
        )

        // MARK: - Listen to Leaderboard

        playerService.listenToLeaderboard(
            currentUserID: userID,

            onUpdate: { [weak self] updatedPlayers in

                Task { @MainActor [weak self] in
                    guard let self,
                          self.activeUserID == userID else {
                        return
                    }

                    self.players = self.includingDemoPlayer(
                        in: updatedPlayers
                    )

                    self.updateCurrentPlayer()
                }
            },

            onError: { [weak self] error in

                Task { @MainActor [weak self] in
                    guard let self else { return }

                    self.profileSyncError = error.localizedDescription
                }
            }
        )
    }

    // MARK: - Add Task

    func addTask(
        title: String,
        details: String,
        priority: TaskPriority,
        dueDate: Date? = nil
    ) {

        guard let userID = activeUserID else {
            taskSyncError = "You must be signed in to save tasks."
            return
        }

        let task = AppTask(
            title: title,
            details: details,
            dueDate: dueDate,
            priority: priority
        )

        // Add immediately to the interface.
        tasks.insert(task, at: 0)

        Task {
            do {
                // Save to Firestore first.
                try await taskService.addTask(
                    task,
                    userID: userID
                )

            } catch {

                guard activeUserID == userID else {
                    return
                }

                taskSyncError = error.localizedDescription

                tasks.removeAll {
                    $0.id == task.id
                }

                return
            }

            // Synchronize with Google Calendar.
            await syncCalendarEvent(
                for: task,
                userID: userID
            )
        }
    }

    private func syncCalendarEvent(
        for task: AppTask,
        userID: String
    ) async {

        await calendarService.restoreConnection()

        guard calendarService.isConnected else {
            return
        }

        do {

            // Create or update the Google Calendar event.
            let eventID = try await calendarService.syncTask(task)

            var updatedTask = task
            updatedTask.googleCalendarEventID = eventID

            // Save the Google event ID in Firestore.
            try await taskService.updateTask(
                updatedTask,
                userID: userID
            )

            // Update local task data.
            if let index = tasks.firstIndex(
                where: { $0.id == task.id }
            ) {
                tasks[index].googleCalendarEventID = eventID
            }

            calendarSyncError = nil

        } catch {

            calendarSyncError = error.localizedDescription

            print(
                "Google Calendar synchronization failed: \(error.localizedDescription)"
            )
        }
    }

    // MARK: - Complete Task

    func completeTask(_ task: AppTask) {

        guard let userID = activeUserID else {
            taskSyncError = "You must be signed in to complete tasks."
            return
        }

        guard let index = tasks.firstIndex(
            where: { $0.id == task.id }
        ) else {
            return
        }

        guard !tasks[index].isCompleted else {
            return
        }

        // Update the local task.
        tasks[index].isCompleted = true

        // Demo rewards.
        points += task.reward
        experience += task.reward

        updateCurrentPlayer()

        let updatedTask = tasks[index]

        // Save completion status to Firestore.
        Task {
            do {
                try await taskService.updateTask(
                    updatedTask,
                    userID: userID
                )

            } catch {

                guard activeUserID == userID else {
                    return
                }

                taskSyncError = error.localizedDescription

                // Revert the completion if saving fails.
                if let index = tasks.firstIndex(
                    where: { $0.id == task.id }
                ) {
                    tasks[index].isCompleted = false
                }

                points = max(0, points - task.reward)
                experience = max(0, experience - task.reward)

                updateCurrentPlayer()
            }
        }
    }

    // MARK: - Delete Task

    func deleteTask(_ task: AppTask) {

        guard let userID = activeUserID else {
            taskSyncError = "You must be signed in to delete tasks."
            return
        }

        guard let existingTask = tasks.first(
            where: { $0.id == task.id }
        ) else {
            return
        }

        // Immediately remove from the interface.
        tasks.removeAll {
            $0.id == task.id
        }

        // Delete from Firestore.
        Task {
            do {
                try await taskService.deleteTask(
                    id: task.id,
                    userID: userID
                )

            } catch {

                guard activeUserID == userID else {
                    return
                }

                taskSyncError = error.localizedDescription

                // Restore the task if deletion fails.
                if !tasks.contains(where: {
                    $0.id == existingTask.id
                }) {
                    tasks.insert(existingTask, at: 0)
                }
            }
        }
    }

    // MARK: - Game Actions (Local Demo)

    func attackPlayer(_ player: Player) -> Bool {

        guard points >= 50 else {
            return false
        }

        guard !player.isCurrentUser else {
            return false
        }

        guard let index = players.firstIndex(
            where: { $0.id == player.id }
        ) else {
            return false
        }

        // Deduct attack cost.
        points -= 50

        // Remove 25 points from the target.
        players[index].points = max(
            0,
            players[index].points - 25
        )

        // Preserve ShadowForge's updated demo score.
        if player.id == demoPlayerID {
            demoPlayerPoints = players[index].points
        }

        updateCurrentPlayer()

        return true
    }

    func defend() -> Bool {

        guard points >= 30 else {
            lastDefenseMessage = "Not enough points to defend."
            return false
        }

        guard !isShieldActive else {
            lastDefenseMessage = "Your shield is already active."
            return false
        }

        // Deduct defense cost.
        points -= 30

        // Activate a 60-second shield.
        shieldExpiresAt = Date().addingTimeInterval(60)

        lastDefenseMessage = "Defense activated! Your shield lasts 60 seconds."

        updateCurrentPlayer()

        return true
    }

    // Simulates an incoming attack against the current player.
    // Returns true if the shield blocks the attack.

    func simulateIncomingAttack() -> Bool {

        if isShieldActive {

            // Consume the shield.
            shieldExpiresAt = nil

            lastDefenseMessage = "Attack blocked! Your shield protected you."

            return true
        }

        // No shield: lose 25 points.
        points = max(0, points - 25)

        lastDefenseMessage = "You were hit! You lost 25 points."

        updateCurrentPlayer()

        return false
    }

    // MARK: - Players

    var players: [Player] = []

    private func includingDemoPlayer(
        in existingPlayers: [Player]
    ) -> [Player] {

        var updatedPlayers = existingPlayers.filter {
            $0.id != demoPlayerID
        }

        updatedPlayers.append(demoPlayer)

        return updatedPlayers
    }

    // MARK: - Helpers

    private func updateCurrentPlayer() {

        guard let index = players.firstIndex(
            where: { $0.isCurrentUser }
        ) else {
            return
        }

        players[index].points = points
        players[index].level = level
    }
}
