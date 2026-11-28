import Foundation

struct ShellOutput {
    var stdout: String
    var stderr: String
    var exitCode: Int
}

final class TerminalRunner: ObservableObject {
    @Published var lines: [String] = []
    @Published var cwd: URL = FileManager.default.homeDirectory

    private let hostName = "futureclub"
    private let userName = "futureclub"

    var prompt: String {
        let dirName = cwd.lastPathComponent.isEmpty ? "/" : cwd.lastPathComponent
        return "\(userName)@\(hostName):\(dirName)$ "
    }

    func appendLine(_ line: String) {
        lines.append(line)
    }

    /// Выполняет команду через локальный shell (/bin/sh) с текущей рабочей директорией.
    /// Возвращает (stdout, stderr, exitCode).
    func execute(_ commandLine: String) async -> ShellOutput {
        let result = await withCheckedContinuation { continuation in
            DispatchQueue.global().async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/bin/sh")
                process.arguments = ["-c", commandLine]
                process.currentDirectoryURL = self.cwd

                let stdoutPipe = Pipe()
                let stderrPipe = Pipe()
                process.standardOutput = stdoutPipe
                process.standardError = stderrPipe

                let group = DispatchGroup()
                var stdoutData = Data()
                var stderrData = Data()

                group.enter()
                stdoutPipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    if !data.isEmpty { stdoutData.append(data) }
                    if !handle.hasBytesAvailable { group.leave() }
                }

                group.enter()
                stderrPipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    if !data.isEmpty { stderrData.append(data) }
                    if !handle.hasBytesAvailable { group.leave() }
                }

                DispatchQueue.global().async {
                    process.run()
                }

                group.wait()
                process.waitUntilExit()

                let output = ShellOutput(
                    stdout: String(data: stdoutData, encoding: .utf8) ?? "",
                    stderr: String(data: stderrData, encoding: .utf8) ?? "",
                    exitCode: Int(process.terminationStatus)
                )
                continuation.resume(returning: output)
            }
        }

        return result
    }

    /// Разбирает `cd <path>` и обновляет рабочую директорию.
    func updateCwdIfNeeded(commandLine: String, exitCode: Int) {
        guard exitCode == 0, commandLine.hasPrefix("cd ") else { return }

        let target = String(commandLine.dropFirst(3)).trimmingCharacters(in: .whitespaces)
        if target == "-" || target == "~" || target.isEmpty { return }

        let path: String
        if target.hasPrefix("/") {
            path = target
        } else {
            path = (cwd.path + "/" + target).replacingOccurrences(of: "//", with: "/")
        }

        let expanded = NSString(string: path).expandingTilde
        let url = URL(fileURLWithPath: expanded, isDirectory: true)
        if FileManager.default.fileExists(atPath: url.path) {
            cwd = url
        }
    }
}
