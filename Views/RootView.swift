
import SwiftUI
import FirebaseAuth


struct RootView: View {

    @Environment(AuthManager.self) private var auth
    @Environment(TaskForgeStore.self) private var store

    var body: some View {

        Group {

            if !auth.isAuthReady {

                ZStack {
                    Color(red: 0.055, green: 0.045, blue: 0.09)
                        .ignoresSafeArea()

                    ProgressView("Loading TaskForge...")
                        .tint(.purple)
                        .foregroundStyle(.white)
                }

            } else if auth.user != nil {

                MainTabView()

            } else {

                AuthView()
            }
        }
        .task(id: auth.user?.uid) {

            store.connectToUser(auth.user?.uid)
        }
        .animation(
            .easeInOut,
            value: auth.user?.uid
        )
    }
}
