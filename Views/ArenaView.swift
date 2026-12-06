import SwiftUI

struct ArenaView: View {

    @Environment(TaskForgeStore.self) private var store

    @State private var selectedPlayer: Player?
    @State private var showingAttackResult = false
    @State private var attackSuccessful = false

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 22) {

                // Arena Header

                VStack(alignment: .leading, spacing: 8) {

                    Text("PLAYER VS PLAYER")
                        .font(.caption.bold())
                        .tracking(2)
                        .foregroundStyle(TaskForgeTheme.purple)

                    Text("The Arena")
                        .font(.largeTitle.bold())

                    Text("Challenge your friends and climb the rankings.")
                        .foregroundStyle(.secondary)
                }

                // Player balance

                ForgeCard {

                    HStack {

                        VStack(alignment: .leading, spacing: 6) {

                            Text("YOUR BALANCE")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text("\(store.points) Points")
                                .font(.title.bold())
                        }

                        Spacer()

                        Image(systemName: "bolt.shield.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.purple)
                    }
                }

                // Attack section

                SectionHeading(
                    title: "Choose Your Opponent",
                    subtitle: "Attack costs 50 points."
                )

                ForEach(
                    store.players.filter {
                        !$0.isCurrentUser
                    }
                ) { player in

                    ForgeCard {

                        HStack(spacing: 12) {

                            Image(systemName: "person.circle.fill")
                                .font(.largeTitle)
                                .foregroundStyle(TaskForgeTheme.purple)

                            VStack(alignment: .leading, spacing: 5) {

                                Text(player.username)
                                    .font(.headline)

                                Text("Level \(player.level)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            VStack(alignment: .trailing) {

                                Text("\(player.points)")
                                    .font(.headline.bold())

                                Text("POINTS")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Button {

                            selectedPlayer = player

                        } label: {

                            HStack {
                                Image(systemName: "flame.fill")
                                Text("Attack · 50 Points")
                            }
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(TaskForgeTheme.purple)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .padding(.top, 12)
                    }
                }

                // Defense

                SectionHeading(title: "Defensive Actions")

                ForgeCard {

                    VStack(alignment: .leading, spacing: 12) {

                        Label(
                            "Activate Shield",
                            systemImage: "shield.fill"
                        )
                        .font(.headline)

                        Text(
                            "Spend 30 points to activate a defensive action."
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Button {

                            attackSuccessful = store.defend()
                            showingAttackResult = true

                        } label: {

                            Text("Activate Shield · 30 Points")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(12)
                                .background(.blue.opacity(0.8))
                                .foregroundStyle(.white)
                                .clipShape(
                                    RoundedRectangle(cornerRadius: 12)
                                )
                        }
                    }
                }
            }
            .padding()
        }
        .background(TaskForgeTheme.background)
        .navigationTitle("Arena")
        .navigationBarTitleDisplayMode(.inline)

        // Attack confirmation

        .confirmationDialog(
            "Attack \(selectedPlayer?.username ?? "Player")?",
            isPresented: Binding(
                get: { selectedPlayer != nil },
                set: {
                    if !$0 { selectedPlayer = nil }
                }
            ),
            titleVisibility: .visible
        ) {

            Button("Confirm Attack · 50 Points", role: .destructive) {

                if let player = selectedPlayer {
                    attackSuccessful = store.attackPlayer(player)
                    showingAttackResult = true
                }

                selectedPlayer = nil
            }

            Button("Cancel", role: .cancel) {
                selectedPlayer = nil
            }
        } message: {
            Text("This will cost 50 points.")
        }

        .alert(
            attackSuccessful ? "Action Successful" : "Insufficient Points",
            isPresented: $showingAttackResult
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(
                attackSuccessful
                ? "Your action has been processed."
                : "You don't have enough points."
            )
        }
    }
}
