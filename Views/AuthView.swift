//
//  AuthView.swift
//  TaskForge
//
//  Created by csuftitan on 12/5/26.
//

import SwiftUI

struct AuthView: View {

    @Environment(AuthManager.self) private var auth

    @State private var isRegistering = false
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""

    var body: some View {

        ZStack {
            Color(red: 0.055, green: 0.045, blue: 0.09)
                .ignoresSafeArea()

            VStack(spacing: 24) {

                Spacer()

                Image(systemName: "flame.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.purple)

                Text("TASKFORGE")
                    .font(.largeTitle.bold())
                    .tracking(3)
                    .foregroundStyle(.white)

                VStack(spacing: 16) {

                    Text(isRegistering ? "Create Account" : "Welcome Back")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    if isRegistering {
                        TextField("Username", text: $username)
                            .textFieldStyle(.roundedBorder)
                    }

                    TextField("Email", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()

                    SecureField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)

                    if let error = auth.errorMessage {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }

                    Button {
                        Task {
                            if isRegistering {
                                await auth.register(
                                    username: username,
                                    email: email,
                                    password: password
                                )
                            } else {
                                await auth.login(
                                    email: email,
                                    password: password
                                )
                            }
                        }
                    } label: {
                        if auth.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text(isRegistering ? "Create Account" : "Log In")
                                .bold()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.purple)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .disabled(auth.isLoading)

                    Button {
                        isRegistering.toggle()
                        auth.errorMessage = nil
                    } label: {
                        Text(
                            isRegistering
                            ? "Already have an account? Log In"
                            : "New to TaskForge? Create Account"
                        )
                        .foregroundStyle(.purple)
                    }
                }
                .padding(24)
                .background(.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 20))

                Spacer()
            }
            .padding()
        }
    }
}
