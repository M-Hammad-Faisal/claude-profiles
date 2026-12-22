import Foundation
import SwiftUI

struct Account: Identifiable, Hashable {
    let name: String
    var running: Bool
    var id: String { name }
}

/// Talks to the bundled `claude-profiles` tool; the app adds no logic of its own.
@MainActor
final class Model: ObservableObject {
    @Published var accounts: [Account] = []
    @Published var output = "Ready."
    @Published var appFound = true
    @Published var signingIn: String?
    @Published var linkRouting = false
    @Published var dailyBackup = false
    @Published var backupFolder: String {
        didSet { UserDefaults.standard.set(backupFolder, forKey: "backupFolder") }
    }

    private var loginProcess: Process?
    private let cliPath: String
    private let agentPath = NSHomeDirectory() + "/Library/LaunchAgents/com.claudeprofiles.sync.plist"

    init() {
        backupFolder = UserDefaults.standard.string(forKey: "backupFolder") ?? NSHomeDirectory() + "/claude-memories-backup"
        cliPath = Model.installCLI()
    }

    /// Copies the tool to a stable place, so launchers and the daily job keep working if this app moves.
    private static func installCLI() -> String {
        let dir = NSHomeDirectory() + "/Library/Application Support/Claude Profiles"
        let target = dir + "/claude-profiles"
        if let bundled = Bundle.main.path(forResource: "claude-profiles", ofType: nil) {
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            if (try? Data(contentsOf: URL(fileURLWithPath: bundled))) != (try? Data(contentsOf: URL(fileURLWithPath: target))) {
                try? FileManager.default.removeItem(atPath: target)
                try? FileManager.default.copyItem(atPath: bundled, toPath: target)
                try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: target)
            }
        }
        return target
    }

    private func environment() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        env["CLAUDE_MEMORY_REPO"] = backupFolder
        env["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin"
        return env
    }

    private func makeProcess(_ args: [String]) -> (Process, Pipe) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [cliPath] + args
        process.environment = environment()
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        return (process, pipe)
    }

    @discardableResult
    private func run(_ args: [String]) async -> (status: Int32, text: String) {
        let (process, pipe) = makeProcess(args)
        return await withCheckedContinuation { continuation in
            let buffer = Buffer()
            pipe.fileHandleForReading.readabilityHandler = { handle in buffer.append(handle.availableData) }
            process.terminationHandler = { finished in
                pipe.fileHandleForReading.readabilityHandler = nil
                buffer.append(pipe.fileHandleForReading.readDataToEndOfFile())
                continuation.resume(returning: (finished.terminationStatus, buffer.text))
            }
            do { try process.run() } catch {
                continuation.resume(returning: (127, "Could not start the tool: \(error.localizedDescription)"))
            }
        }
    }

    func refresh() async {
        let result = await run(["status"])
        appFound = !result.text.contains("Claude.app not found")
        if result.status == 0 {
            accounts = result.text.split(separator: "\n").compactMap { line in
                let parts = line.split(separator: "\t")
                guard parts.count == 2 else { return nil }
                return Account(name: String(parts[0]), running: parts[1] == "running")
            }
        }
        let routing = await run(["link-routing", "status"])
        linkRouting = routing.text == "on"
        dailyBackup = FileManager.default.fileExists(atPath: agentPath)
    }

    private func report(_ title: String, _ args: [String]) async {
        output = "\(title)…"
        let result = await run(args)
        output = result.text.isEmpty ? "Done." : result.text
        await refresh()
    }

    func add(_ name: String) async { await report("Adding \(name)", ["create", name]) }
    func open(_ name: String) async { await report("Opening \(name)", ["open", name]) }
    func remove(_ name: String) async { await report("Removing \(name)", ["remove", name]) }
    func checkSetup() async { await report("Checking", ["doctor"]) }
    func backUpNow() async { await report("Backing up", ["sync"]) }

    func gitIdentity(_ name: String, user: String, email: String) async {
        await report("Saving identity", ["git-identity", name, user, email])
    }

    func setLinkRouting(_ on: Bool) async {
        await report("Updating links", ["link-routing", on ? "on" : "off"])
    }

    func setDailyBackup(_ on: Bool) async {
        await report("Updating schedule", on ? ["schedule", "9"] : ["unschedule"])
    }

    func signIn(_ name: String) async {
        guard signingIn == nil else { return }
        signingIn = name
        output = "Sign in to \(name) in its window. Other accounts can stay open."
        let (process, pipe) = makeProcess(["login", name])
        loginProcess = process
        let text: String = await withCheckedContinuation { continuation in
            process.terminationHandler = { _ in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                continuation.resume(returning: String(decoding: data, as: UTF8.self))
            }
            do { try process.run() } catch { continuation.resume(returning: "Could not start sign-in.") }
        }
        loginProcess = nil
        signingIn = nil
        output = text.contains("Signed in.") ? "Signed in to \(name)." : "Sign-in to \(name) was cancelled or timed out. Links are back to normal."
        await refresh()
    }

    func cancelSignIn() { loginProcess?.terminate() }
}

private final class Buffer: @unchecked Sendable {
    private var data = Data()
    private let lock = NSLock()
    func append(_ chunk: Data) { lock.lock(); data.append(chunk); lock.unlock() }
    var text: String {
        lock.lock(); defer { lock.unlock() }
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
