
import SwiftUI
import Observation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import FirebaseFunctions
import GoogleSignIn

@main
struct TaskForgeApp: App {

    @State private var store: TaskForgeStore
    @State private var authManager: AuthManager

    init() {

        // Initialize Firebase.
        FirebaseApp.configure()

        // Initialize application services.
        _store = State(
            initialValue: TaskForgeStore()
        )

        _authManager = State(
            initialValue: AuthManager()
        )
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(authManager)
                .preferredColorScheme(.dark)

                // Handle Google Sign-In redirects.
                .onOpenURL { url in
                    GIDSignIn.sharedInstance.handle(url)
                }
        }
    }
}
