import SwiftUI

struct MainTabView: View {

    var body: some View {

        TabView {

            NavigationStack {
                DashboardView()
            }
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }

            NavigationStack {
                TasksView()
            }
            .tabItem {
                Label("Tasks", systemImage: "checklist")
            }

            NavigationStack {
                ArenaView()
            }
            .tabItem {
                Label("Arena", systemImage: "swords")
            }

            NavigationStack {
                GroupsView()
            }
            .tabItem {
                Label("Groups", systemImage: "person.2.fill")
            }

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
        .tint(.purple)
    }
}
