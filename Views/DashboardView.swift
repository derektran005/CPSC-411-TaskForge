import SwiftUI

struct DashboardView: View {

    @Environment(TaskForgeStore.self) private var store

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 22) {

                // Welcome

                VStack(alignment: .leading, spacing: 5) {

                    Text("WELCOME BACK")
                        .font(.caption.bold())
                        .tracking(2)
                        .foregroundStyle(TaskForgeTheme.purple)

                    Text(store.username)
                        .font(.largeTitle.bold())

                    Text("Ready to get things done?")
                        .foregroundStyle(.secondary)
                }

                // Level and XP

                ForgeCard {

                    VStack(alignment: .leading, spacing: 12) {

                        HStack {
                            Text("LEVEL \(store.level)")
                                .font(.headline.bold())

                            Spacer()

                            Image(systemName: "crown.fill")
                                .foregroundStyle(.yellow)
                        }

                        ProgressView(
                            value: store.experienceProgress
                        )
                        .tint(TaskForgeTheme.purple)

                        Text(
                            "\(store.experience % 1000) / 1000 XP"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }

                // Stats

                HStack(spacing: 12) {

                    StatCard(
                        title: "Available Points",
                        value: "\(store.points)",
                        icon: "bolt.fill"
                    )

                    StatCard(
                        title: "Completed Tasks",
                        value: "\(store.completedTasks)",
                        icon: "checkmark.circle.fill"
                    )
                }

                // Tasks

                SectionHeading(
                    title: "Today's Tasks",
                    subtitle: "Complete tasks to earn rewards."
                )

                ForgeCard {

                    VStack(spacing: 12) {

                        if store.pendingTasks.isEmpty {

                            Text("All caught up! Great work.")
                                .foregroundStyle(.secondary)

                        } else {

                            ForEach(
                                store.pendingTasks.prefix(4)
                            ) { task in

                                TaskRow(task: task) {
                                    store.completeTask(task)
                                }
                            }
                        }
                    }
                }

                // Leaderboard

                SectionHeading(
                    title: "Leaderboard",
                    subtitle: "See how you compare."
                )

                ForgeCard {

                    VStack(spacing: 14) {

                        ForEach(
                            store.players.sorted {
                                $0.points > $1.points
                            }
                        ) { player in

                            HStack {

                                Text(
                                    player.isCurrentUser
                                    ? "★"
                                    : "•"
                                )
                                .foregroundStyle(
                                    TaskForgeTheme.purple
                                )

                                Text(player.username)
                                    .font(.subheadline.bold())

                                Spacer()

                                Text("\(player.points) pts")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(TaskForgeTheme.background)
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.inline)
    }
}
