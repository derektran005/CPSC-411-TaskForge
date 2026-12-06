//
//  FirestorePlayerService.swift
//  TaskForge
//
//  Created by csuftitan on 12/5/26.
//


import Foundation
import FirebaseFirestore

struct PlayerProfile {
    let username: String
    let points: Int
    let experience: Int
}

final class FirestorePlayerService {

    private let db = Firestore.firestore()

    private var profileListener: ListenerRegistration?
    private var leaderboardListener: ListenerRegistration?

    // MARK: - Player Profile

    func listenToProfile(
        userID: String,
        onUpdate: @escaping (PlayerProfile) -> Void,
        onError: @escaping (Error) -> Void
    ) {

        profileListener?.remove()

        profileListener = db.collection("users")
            .document(userID)
            .addSnapshotListener { snapshot, error in

                if let error {
                    DispatchQueue.main.async {
                        onError(error)
                    }
                    return
                }

                guard let data = snapshot?.data() else {
                    let error = NSError(
                        domain: "TaskForge",
                        code: 404,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Player profile not found."
                        ]
                    )

                    DispatchQueue.main.async {
                        onError(error)
                    }
                    return
                }

                let profile = PlayerProfile(
                    username: data["username"] as? String ?? "Player",
                    points: data["points"] as? Int ?? 0,
                    experience: data["experience"] as? Int ?? 0
                )

                DispatchQueue.main.async {
                    onUpdate(profile)
                }
            }
    }

    // MARK: - Leaderboard

    func listenToLeaderboard(
        currentUserID: String,
        onUpdate: @escaping ([Player]) -> Void,
        onError: @escaping (Error) -> Void
    ) {

        leaderboardListener?.remove()

        leaderboardListener = db.collection("users")
            .order(by: "points", descending: true)
            .limit(to: 50)
            .addSnapshotListener { snapshot, error in

                if let error {
                    DispatchQueue.main.async {
                        onError(error)
                    }
                    return
                }

                let players = snapshot?.documents.compactMap {
                    document -> Player? in

                    let data = document.data()

                    guard let username = data["username"] as? String else {
                        return nil
                    }

                    let points = data["points"] as? Int ?? 0
                    let experience = data["experience"] as? Int ?? 0

                    return Player(
                        id: document.documentID,
                        username: username,
                        points: points,
                        level: (experience / 1000) + 1,
                        isCurrentUser: document.documentID == currentUserID
                    )

                } ?? []

                DispatchQueue.main.async {
                    onUpdate(players)
                }
            }
    }

    // MARK: - Stop Listeners

    func stopListening() {
        profileListener?.remove()
        leaderboardListener?.remove()

        profileListener = nil
        leaderboardListener = nil
    }
}
