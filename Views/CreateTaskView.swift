
import SwiftUI

struct CreateTaskView: View {

    @Environment(TaskForgeStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    // MARK: - Task Details

    @State private var title = ""
    @State private var details = ""
    @State private var priority: TaskPriority = .medium

    // MARK: - Scheduling

    @State private var hasDueDate = true

    @State private var dueDate = Calendar.current.date(
        byAdding: .day,
        value: 1,
        to: Date()
    ) ?? Date()

    var body: some View {

        NavigationStack {

            Form {

                // MARK: - Basic Information

                Section("Task Details") {

                    TextField(
                        "Task Name",
                        text: $title
                    )

                    TextField(
                        "Description",
                        text: $details,
                        axis: .vertical
                    )
                    .lineLimit(3...5)
                }

                // MARK: - Priority

                Section("Difficulty") {

                    Picker(
                        "Priority",
                        selection: $priority
                    ) {

                        ForEach(TaskPriority.allCases) { level in

                            Text(
                                "\(level.rawValue.capitalized) (+\(level.reward) XP)"
                            )
                            .tag(level)
                        }
                    }

                    LabeledContent(
                        "Point Reward",
                        value: "\(priority.reward) points"
                    )
                }

                // MARK: - Due Date

                Section("Schedule") {

                    Toggle(
                        "Set Due Date",
                        isOn: $hasDueDate
                    )

                    if hasDueDate {

                        DatePicker(
                            "Due Date",
                            selection: $dueDate,
                            in: Calendar.current.startOfDay(for: Date())...,
                            displayedComponents: .date
                        )

                        Label(
                            "This task will be added to Google Calendar when connected.",
                            systemImage: "calendar"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Create Task")
            .navigationBarTitleDisplayMode(.inline)

            // MARK: - Navigation Buttons

            .toolbar {

                ToolbarItem(placement: .cancellationAction) {

                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {

                    Button("Create") {
                        createTask()
                    }
                    .disabled(
                        title.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty
                    )
                }
            }
        }
    }

    // MARK: - Create Task

    private func createTask() {

        store.addTask(
            title: title.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            details: details,
            priority: priority,
            dueDate: hasDueDate
                ? Calendar.current.startOfDay(for: dueDate)
                : nil
        )
        dismiss()
    }
}
