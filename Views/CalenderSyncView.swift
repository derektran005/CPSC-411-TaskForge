//
//  CalenderSyncView.swift
//  TaskForge
//
//  Created by csuftitan on 12/5/26.
//


import SwiftUI

struct CalendarSyncView: View {

    @State private var calendar = GoogleCalendarService()

    var body: some View {

        ZStack {
            Color(red: 0.055, green: 0.045, blue: 0.09)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Google Calendar")
                            .font(.title.bold())
                            .foregroundStyle(.white)

                        Text("Connect your calendar to synchronize your TaskForge tasks.")
                            .font(.subheadline)
                            .foregroundStyle(.gray)
                    }

                    // Connection Status
                    VStack(alignment: .leading, spacing: 12) {

                        HStack {
                            Image(systemName: "calendar")
                                .foregroundStyle(.purple)
                                .font(.title2)

                            Text("Calendar Connection")
                                .font(.headline)
                                .foregroundStyle(.white)

                            Spacer()

                            Circle()
                                .fill(
                                    calendar.isConnected
                                    ? Color.green
                                    : Color.gray
                                )
                                .frame(width: 10, height: 10)
                        }

                        if calendar.isConnected {

                            Text("Connected as \(calendar.accountEmail)")
                                .font(.subheadline)
                                .foregroundStyle(.green)

                            Button {
                                Task {
                                    do {
                                        try await calendar.loadUpcomingEvents()
                                    } catch {
                                        calendar.errorMessage =
                                            error.localizedDescription
                                    }
                                }
                            } label: {
                                Label(
                                    "Refresh Calendar",
                                    systemImage: "arrow.clockwise"
                                )
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.purple)

                            Button("Disconnect Google Calendar") {
                                calendar.disconnect()
                            }
                            .foregroundStyle(.red)

                        } else {

                            Text("No Google account connected.")
                                .foregroundStyle(.gray)

                            Button {
                                Task {
                                    await calendar.connect()
                                }
                            } label: {
                                Label(
                                    "Connect Google Calendar",
                                    systemImage: "link"
                                )
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.purple)
                        }
                    }
                    .padding()
                    .background(.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                    // Loading
                    if calendar.isLoading {
                        ProgressView("Loading calendar...")
                            .tint(.purple)
                            .foregroundStyle(.white)
                    }

                    // Errors
                    if let error = calendar.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .textSelection(.enabled)
                    }

                    // Events
                    if calendar.isConnected {

                        VStack(alignment: .leading, spacing: 12) {

                            Text("Upcoming Events")
                                .font(.headline)
                                .foregroundStyle(.white)

                            Text("Showing events from the next 30 days.")
                                .font(.caption)
                                .foregroundStyle(.gray)

                            if calendar.events.isEmpty {

                                Text("No upcoming events found.")
                                    .foregroundStyle(.gray)
                                    .padding()

                            } else {

                                ForEach(calendar.events) { event in

                                    VStack(alignment: .leading, spacing: 6) {

                                        Text(event.displayTitle)
                                            .font(.headline)
                                            .foregroundStyle(.white)

                                        Text(event.displayDate)
                                            .font(.caption)
                                            .foregroundStyle(.purple)

                                        if let description = event.description,
                                           !description.isEmpty {
                                            Text(description)
                                                .font(.caption)
                                                .foregroundStyle(.gray)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding()
                                    .background(.white.opacity(0.05))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Calendar")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await calendar.restoreConnection()

            if calendar.isConnected {
                do {
                    try await calendar.loadUpcomingEvents()
                } catch {
                    calendar.errorMessage = error.localizedDescription
                }
            }
        }
    }
}
