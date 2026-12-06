
import Foundation
import Observation
import FirebaseAuth
import FirebaseFirestore

@MainActor
@Observable
final class AuthManager {

    // MARK: - User State

    var user: FirebaseAuth.User?
    var isAuthReady = false
    var isLoading = false
    var errorMessage: String?

    private let db = Firestore.firestore()

    private var authListener: AuthStateDidChangeListenerHandle?

    // MARK: - Initialization

    init() {
        authListener = Auth.auth().addStateDidChangeListener {
            [weak self] _, user in

            Task { @MainActor [weak self] in
                self?.user = user
                self?.isAuthReady = true
            }
        }
    }

    // MARK: - Register

    func register(
        username: String,
        email: String,
        password: String
    ) async {

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let result = try await Auth.auth()
                .createUser(
                    withEmail: email,
                    password: password
                )

            let userID = result.user.uid

            // Create the player's Firestore profile.
            try await db.collection("users")
                .document(userID)
                .setData([
                    "uid": userID,
                    "username": username,
                    "points": 0,
                    "experience": 0,
                    "level": 1,
                    "createdAt": FieldValue.serverTimestamp()
                ])

            user = result.user

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Login

    func login(
        email: String,
        password: String
    ) async {

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let result = try await Auth.auth()
                .signIn(
                    withEmail: email,
                    password: password
                )

            user = result.user

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Logout

    func logout() {

        do {
            try Auth.auth().signOut()
            user = nil

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
