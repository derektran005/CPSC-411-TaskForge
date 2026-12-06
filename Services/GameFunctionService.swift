//
//  GameFunctionService.swift
//  TaskForge
//
//  Created by csuftitan on 12/5/26.
//


import Foundation
import FirebaseFunctions

@MainActor
final class GameFunctionsService {

    private let functions = Functions.functions(
        region: "us-central1"
    )

    // MARK: - Complete Task

    func completeTask(taskID: String) async throws
        -> [String: Any] {

        let result = try await functions
            .httpsCallable("completeTask")
            .call([
                "taskId": taskID
            ])

        guard let data = result.data as? [String: Any] else {
            throw NSError(
                domain: "TaskForge",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Invalid task completion response."
                ]
            )
        }

        return data
    }

    // MARK: - Attack Player

    func attackPlayer(targetUserID: String) async throws
        -> [String: Any] {

        let result = try await functions
            .httpsCallable("attackPlayer")
            .call([
                "targetUserID": targetUserID
            ])

        guard let data = result.data as? [String: Any] else {
            throw NSError(
                domain: "TaskForge",
                code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Invalid attack response."
                ]
            )
        }

        return data
    }

    // MARK: - Defend

    func defend() async throws -> [String: Any] {

        let result = try await functions
            .httpsCallable("defend")
            .call([:])

        guard let data = result.data as? [String: Any] else {
            throw NSError(
                domain: "TaskForge",
                code: 3,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Invalid defense response."
                ]
            )
        }

        return data
    }
}

