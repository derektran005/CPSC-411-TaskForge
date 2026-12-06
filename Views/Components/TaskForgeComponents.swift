import SwiftUI

enum TaskForgeTheme {

    static let background = Color(
        red: 0.055, green: 0.05, blue: 0.09
    )

    static let card = Color(
        red: 0.105, green: 0.09, blue: 0.15
    )

    static let purple = Color(
        red: 0.62, green: 0.40, blue: 1.0
    )

    static let muted = Color.gray.opacity(0.75)
}

struct ForgeCard<Content: View>: View {

    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TaskForgeTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct SectionHeading: View {

    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title3.bold())

            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(TaskForgeTheme.muted)
            }
        }
    }
}

struct StatCard: View {

    let title: String
    let value: String
    let icon: String

    var body: some View {
        ForgeCard {
            VStack(alignment: .leading, spacing: 12) {

                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(TaskForgeTheme.purple)

                Text(value)
                    .font(.title.bold())

                Text(title)
                    .font(.caption)
                    .foregroundStyle(TaskForgeTheme.muted)
            }
        }
    }
}

struct TaskRow: View {

    let task: AppTask
    let onComplete: () -> Void

    var body: some View {
        HStack(spacing: 12) {

            Button(action: onComplete) {
                Image(
                    systemName: task.isCompleted
                    ? "checkmark.circle.fill"
                    : "circle"
                )
                .font(.title2)
                .foregroundStyle(
                    task.isCompleted
                    ? .green
                    : TaskForgeTheme.muted
                )
            }
            .disabled(task.isCompleted)

            VStack(alignment: .leading, spacing: 5) {

                Text(task.title)
                    .font(.subheadline.bold())
                    .strikethrough(task.isCompleted)
                    .foregroundStyle(
                        task.isCompleted ? .gray : .white
                    )

                Text(task.priority.rawValue)
                    .font(.caption)
                    .foregroundStyle(TaskForgeTheme.muted)
            }

            Spacer()

            Text("+\(task.reward)")
                .font(.subheadline.bold())
                .foregroundStyle(.green)
        }
        .padding(.vertical, 8)
    }
}
