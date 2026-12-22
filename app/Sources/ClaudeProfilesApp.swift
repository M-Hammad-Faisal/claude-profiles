import SwiftUI
import AppKit
import Combine

@main
struct ClaudeProfilesApp: App {
    var body: some Scene {
        WindowGroup("Claude Profiles") {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}

struct ContentView: View {
    @StateObject private var model = Model()
    @State private var newName = ""
    @State private var identityFor: Account?
    @State private var removeTarget: Account?
    @State private var gitUser = ""
    @State private var gitEmail = ""
    private let timer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !model.appFound {
                Label("The Claude app was not found. Install it from claude.ai/download, then reopen this window.", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
            accountsBox
            addRow
            linksBox
            backupBox
            statusBox
        }
        .padding(18)
        .frame(width: 580)
        .task { await model.refresh() }
        .onReceive(timer) { _ in Task { await model.refresh() } }
        .sheet(item: $identityFor) { account in identitySheet(account) }
        .confirmationDialog("Remove \(removeTarget?.name ?? "")?", isPresented: Binding(get: { removeTarget != nil }, set: { if !$0 { removeTarget = nil } })) {
            Button("Remove launcher", role: .destructive) {
                if let target = removeTarget { Task { await model.remove(target.name) } }
                removeTarget = nil
            }
        } message: { Text("Its login, settings and memories are kept on disk.") }
    }

    private var accountsBox: some View {
        GroupBox("Accounts") {
            VStack(alignment: .leading, spacing: 0) {
                if model.accounts.isEmpty {
                    Text("No accounts yet. Type a name below (for example \"work\") and press Add account.")
                        .foregroundStyle(.secondary).padding(8)
                }
                ForEach(model.accounts) { account in
                    HStack(spacing: 10) {
                        Circle().fill(account.running ? Color.green : Color.gray.opacity(0.4)).frame(width: 9, height: 9)
                        Text(account.name).font(.headline)
                        Text(account.running ? "running" : "closed").foregroundStyle(.secondary)
                        Spacer()
                        if model.signingIn == account.name {
                            ProgressView().controlSize(.small)
                            Text("Waiting for sign-in…").foregroundStyle(.secondary)
                            Button("Cancel") { model.cancelSignIn() }
                        } else {
                            Button("Open") { Task { await model.open(account.name) } }
                            Button("Sign in") { Task { await model.signIn(account.name) } }
                                .disabled(model.signingIn != nil)
                            Menu("More") {
                                Button("Git identity…") { identityFor = account }
                                Button("Remove…", role: .destructive) { removeTarget = account }
                            }.fixedSize()
                        }
                    }
                    .padding(.vertical, 6).padding(.horizontal, 8)
                    Divider()
                }
            }
        }
    }

    private var addRow: some View {
        HStack {
            TextField("New account name, e.g. work", text: $newName)
                .textFieldStyle(.roundedBorder)
                .onSubmit(add)
            Button("Add account", action: add).disabled(!validName)
        }
    }

    private var validName: Bool {
        newName.range(of: "^[a-z0-9][a-z0-9-]*$", options: .regularExpression) != nil
    }

    private func add() {
        guard validName else { return }
        let name = newName
        newName = ""
        Task { await model.add(name) }
    }

    private var linksBox: some View {
        GroupBox("Links") {
            VStack(alignment: .leading, spacing: 4) {
                Toggle("Open claude:// links in the account in front (asks if unclear)", isOn: Binding(
                    get: { model.linkRouting }, set: { on in Task { await model.setLinkRouting(on) } }))
                Text("Notification clicks cannot be redirected; macOS chooses the account.")
                    .font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
        }
    }

    private var backupBox: some View {
        GroupBox("Memory backup") {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    TextField("Backup folder", text: $model.backupFolder).textFieldStyle(.roundedBorder)
                    Button("Choose…", action: chooseFolder)
                }
                HStack {
                    Button("Back up now") { Task { await model.backUpNow() } }
                    Toggle("Back up daily at 9:00", isOn: Binding(
                        get: { model.dailyBackup }, set: { on in Task { await model.setDailyBackup(on) } }))
                }
                Text("Add a private Git remote inside the folder to push backups. Memories can contain work information.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(4)
        }
    }

    private var statusBox: some View {
        GroupBox("Status") {
            VStack(alignment: .leading, spacing: 8) {
                ScrollView {
                    Text(model.output).font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                }.frame(height: 90)
                Button("Check setup") { Task { await model.checkSetup() } }
            }.padding(4)
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url { model.backupFolder = url.path }
    }

    private func identitySheet(_ account: Account) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Git identity for \(account.name)").font(.headline)
            Text("Commits made inside this account use this name and email.").font(.caption).foregroundStyle(.secondary)
            TextField("Name", text: $gitUser).textFieldStyle(.roundedBorder)
            TextField("Email", text: $gitEmail).textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("Cancel") { identityFor = nil }
                Button("Save") {
                    let name = account.name, user = gitUser, email = gitEmail
                    identityFor = nil
                    Task { await model.gitIdentity(name, user: user, email: email) }
                }.disabled(gitUser.isEmpty || gitEmail.isEmpty).keyboardShortcut(.defaultAction)
            }
        }.padding(20).frame(width: 380)
    }
}
