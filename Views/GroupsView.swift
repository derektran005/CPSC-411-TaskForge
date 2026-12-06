import SwiftUI

struct GroupsView: View {

    @Environment(TaskForgeStore.self) private var store

    var rankedPlayers: [Player] {
        store.players.sorted {
            $0.points > $1.points
        }
    }

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 20) {

                VStack(alignment: .leading, spacing: 6) {

                    Text("YOUR COMMUNITY")
                        .font(.caption.bold())
                        .tracking(2)
                        .foregroundStyle(TaskForgeTheme.purple)

                    Text("Friends & Groups")
                        .font(.largeTitle.bold())
                }

                // Group card

                ForgeCard {

                    HStack {

                        Image(systemName: "person.3.fill")
                            .font(.largeTitle)
                            .foregroundStyle(TaskForgeTheme.purple)

                        VStack(alignment: .leading, spacing: 5) {

                            Text("The Productivity Club")
                                .font(.headline)

                            Text("\(store.players.count) Members")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                    }
                }

                // Group leaderboard

                SectionHeading(
                    title: "Weekly Leaderboard",
                    subtitle: "Rankings based on available points."
                )

                ForgeCard {

                    VStack(spacing: 18) {

                        ForEach(
                            Array(rankedPlayers.enumerated()),
                            id: \.element.id
                        ) { index, player in

                            HStack(spacing: 12) {

                                Text("#\(index + 1)")
                                    .font(.headline)
                                    .foregroundStyle(
                                        index == 0
                                        ? .yellow
                                        : .secondary
                                    )
                                    .frame(width: 30)

                                Image(
                                    systemName: "person.crop.circle.fill"
                                )
                                .font(.title2)
                                .foregroundStyle(
                                    TaskForgeTheme.purple
                                )

                                VStack(alignment: .leading) {

                                    Text(player.username)
                                        .font(.subheadline.bold())

                                    Text("Level \(player.level)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Text("\(player.points) pts")
                                    .font(.subheadline.bold())
                            }
                        }
                    }
                }

                // Friends

                SectionHeading(title: "Friends")

                ForgeCard {

                    VStack(alignment: .leading, spacing: 12) {

                        Label(
                            "Invite friends",
                            systemImage: "person.badge.plus"
                        )
                        .font(.headline)

                        Text(
                            "Invite your friends to compete and complete tasks together."
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Button("Invite Friends") {
                            // Implement invite links later.
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TaskForgeTheme.purple)
                    }
                }
            }
            .padding()
        }
        .background(TaskForgeTheme.background)
        .navigationTitle("Groups")
        .navigationBarTitleDisplayMode(.inline)
    }
}
