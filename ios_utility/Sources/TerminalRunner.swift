import Foundation

struct ShellOutput {
    var stdout: String
    var stderr: String
    var exitCode: Int
}

final class TerminalRunner: ObservableObject {
    @Published var lines: [String] = []
    @Published var cwd: URL = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)

    private let hostName = "futureclub"
    private let userName = "futureclub"

    var prompt: String {
        let dirName = cwd.lastPathComponent.isEmpty ? "/" : cwd.lastPathComponent
        return "\(userName)@\(hostName):\(dirName)$ "
    }

    func appendLine(_ line: String) {
        lines.append(line)
    }

    /// Выполняет базовые команды файловой системы и оболочки в среде iOS.
    func execute(_ commandLine: String) async -> ShellOutput {
        let trimmed = commandLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ShellOutput(stdout: "", stderr: "", exitCode: 0)
        }

        let parts = trimmed.split(separator: " ", maxSplits: 1).map(String.init)
        let cmd = parts.first ?? ""
        let arg = parts.dropFirst().first?.trimmingCharacters(in: .whitespaces) ?? ""
        let fm = FileManager.default

        switch cmd {
        case "help":
            return ShellOutput(
                stdout: "Доступные команды iOS sandbox: pwd, ls, cd, mkdir, touch, cat, rm, echo, whoami, uname, clear",
                stderr: "",
                exitCode: 0
            )
        case "clear":
            await MainActor.run { self.lines.removeAll() }
            return ShellOutput(stdout: "", stderr: "", exitCode: 0)
        case "pwd":
            return ShellOutput(stdout: cwd.path, stderr: "", exitCode: 0)
        case "whoami":
            return ShellOutput(stdout: userName, stderr: "", exitCode: 0)
        case "uname":
            return ShellOutput(stdout: "Darwin iOS (FutureClub Sandbox)", stderr: "", exitCode: 0)
        case "echo":
            return ShellOutput(stdout: arg, stderr: "", exitCode: 0)
        case "ls":
            let targetURL = arg.isEmpty ? cwd : resolveURL(arg)
            do {
                let items = try fm.contentsOfDirectory(atPath: targetURL.path)
                return ShellOutput(stdout: items.sorted().joined(separator: "\n"), stderr: "", exitCode: 0)
            } catch {
                return ShellOutput(stdout: "", stderr: "ls: \(error.localizedDescription)", exitCode: 1)
            }
        case "cd":
            if arg.isEmpty || arg == "~" {
                await MainActor.run {
                    self.cwd = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
                }
                return ShellOutput(stdout: "", stderr: "", exitCode: 0)
            }
            let targetURL = resolveURL(arg)
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: targetURL.path, isDirectory: &isDir), isDir.boolValue {
                return ShellOutput(stdout: "", stderr: "", exitCode: 0)
            } else {
                return ShellOutput(stdout: "", stderr: "cd: no such directory: \(arg)", exitCode: 1)
            }
        case "mkdir":
            guard !arg.isEmpty else {
                return ShellOutput(stdout: "", stderr: "mkdir: missing operand", exitCode: 1)
            }
            let targetURL = resolveURL(arg)
            do {
                try fm.createDirectory(at: targetURL, withIntermediateDirectories: true)
                return ShellOutput(stdout: "", stderr: "", exitCode: 0)
            } catch {
                return ShellOutput(stdout: "", stderr: "mkdir: \(error.localizedDescription)", exitCode: 1)
            }
        case "touch":
            guard !arg.isEmpty else {
                return ShellOutput(stdout: "", stderr: "touch: missing file operand", exitCode: 1)
            }
            let targetURL = resolveURL(arg)
            if !fm.fileExists(atPath: targetURL.path) {
                fm.createFile(atPath: targetURL.path, contents: Data())
            }
            return ShellOutput(stdout: "", stderr: "", exitCode: 0)
        case "cat":
            guard !arg.isEmpty else {
                return ShellOutput(stdout: "", stderr: "cat: missing file operand", exitCode: 1)
            }
            let targetURL = resolveURL(arg)
            do {
                let text = try String(contentsOf: targetURL, encoding: .utf8)
                return ShellOutput(stdout: text, stderr: "", exitCode: 0)
            } catch {
                return ShellOutput(stdout: "", stderr: "cat: \(error.localizedDescription)", exitCode: 1)
            }
        case "rm":
            guard !arg.isEmpty else {
                return ShellOutput(stdout: "", stderr: "rm: missing operand", exitCode: 1)
            }
            let cleanArg = arg.replacingOccurrences(of: "-rf ", with: "").replacingOccurrences(of: "-r ", with: "")
            let targetURL = resolveURL(cleanArg)
            do {
                try fm.removeItem(at: targetURL)
                return ShellOutput(stdout: "", stderr: "", exitCode: 0)
            } catch {
                return ShellOutput(stdout: "", stderr: "rm: \(error.localizedDescription)", exitCode: 1)
            }
        default:
            return ShellOutput(
                stdout: "",
                stderr: "\(cmd): command not available in iOS sandbox (type 'help')",
                exitCode: 127
            )
        }
    }

    private func resolveURL(_ target: String) -> URL {
        let expanded = NSString(string: target).expandingTildeInPath
        if expanded.hasPrefix("/") {
            return URL(fileURLWithPath: expanded).standardized
        }
        return cwd.appendingPathComponent(expanded).standardized
    }

    /// Разбирает `cd <path>` и обновляет рабочую директорию.
    func updateCwdIfNeeded(commandLine: String, exitCode: Int) {
        guard exitCode == 0, commandLine.hasPrefix("cd ") else { return }

        let target = String(commandLine.dropFirst(3)).trimmingCharacters(in: .whitespaces)
        if target == "-" || target == "~" || target.isEmpty { return }

        let url = resolveURL(target)
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
            cwd = url
        }
    }
}
