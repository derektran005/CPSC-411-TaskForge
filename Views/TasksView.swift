import SwiftUI

struct TasksView: View {

    @Environment(TaskForgeStore.self) private var store

    @State private var showingCreateTask = false
    @State private var showingCompleted = false

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 20) {

                ForgeCard {

                    HStack {

                        VStack(alignment: .leading) {
                            Text("Available Points")
                                .foregroundStyle(.secondary)

                            Text("\(store.points)")
                                .font(.largeTitle.bold())
                        }

                        Spacer()

                        Image(systemName: "bolt.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.yellow)
                    }
                }

                HStack {
                    SectionHeading(
                        title: "Your Tasks",
                        subtitle: "\(store.pendingTasks.count) remaining"
                    )

                    Spacer()

                    Button {
                        showingCreateTask = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title)
                            .foregroundStyle(TaskForgeTheme.purple)
                    }
                }

                ForgeCard {

                    VStack(spacing: 12) {

                        if store.pendingTasks.isEmpty {
                            ContentUnavailableView(
                                "No Tasks",
                                systemImage: "checkmark.circle",
                                description: Text(
                                    "Create a task to get started."
                                )
                            )
                        }

                        ForEach(store.pendingTasks) { task in

                            TaskRow(task: task) {
                                store.completeTask(task)
                            }

                            if task.id != store.pendingTasks.last?.id {
                                Divider()
                            }
                        }
                    }
                }

                Button {
                    showingCompleted.toggle()
                } label: {
                    HStack {
                        Text("Completed Tasks")

                        Spacer()

                        Text("\(store.completedTasks)")

                        Image(
                            systemName: showingCompleted
                            ? "chevron.up"
                            : "chevron.down"
                        )
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                }

                if showingCompleted {

                    ForgeCard {
                        ForEach(
                            store.tasks.filter { $0.isCompleted }
                        ) { task in

                            TaskRow(
                                task: task,
                                onComplete: {}
                            )
                        }
                    }
                }
            }
            .padding()
        }
        .background(TaskForgeTheme.background)
        .navigationTitle("Tasks")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingCreateTask = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingCreateTask) {
            CreateTaskView()
        }
    }
}
