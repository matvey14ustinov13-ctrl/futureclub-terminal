import SwiftUI

struct TerminalView: View {
    @StateObject private var runner = TerminalRunner()
    @State private var input: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                ScrollViewReader { proxy in
                    TerminalLinesView(lines: runner.lines)
                        .onAppear {
                            proxy.scrollTo(at: .bottom, anchor: .bottom)
                        }
                        .onChange(of: runner.lines.count) { _ in
                            proxy.scrollTo(at: .bottom, anchor: .bottom)
                        }
                }
                .background(Color.black)
            }

            Divider()
                .background(Color.gray)

            HStack(alignment: .bottom) {
                Text(runner.prompt)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(Color.green)

                TextField("Команда", text: $input)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(Color.green)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .submitLabel(.default)
                    .onSubmit {
                        run()
                    }

                Button(action: {
                    run()
                }) {
                    Text("Выполнить")
                        .font(.system(.body, design: .monospaced))
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(10)
            .background(Color.gray.opacity(0.25))
        }
        .onAppear {
            isFocused = true
        }
    }

    private func run() {
        let command = input.trimmingCharacters(in: .whitespaces)
        guard !command.isEmpty else { return }
        input = ""

        runner.appendLine(runner.prompt + command)

        Task { @MainActor in
            let result = await runner.execute(command)
            if !result.stdout.isEmpty {
                let outLines = result.stdout
                    .split(separator: "\n", omittingEmptySubsequences: false)
                    .map(String.init)
                for line in outLines where !line.isEmpty {
                    runner.appendLine(line)
                }
            }
            if !result.stderr.isEmpty {
                let errLines = result.stderr
                    .split(separator: "\n", omittingEmptySubsequences: false)
                    .map(String.init)
                for line in errLines where !line.isEmpty {
                    runner.appendLine("ошибка: \(line)")
                }
            }
            runner.updateCwdIfNeeded(commandLine: command, exitCode: result.exitCode)
            if result.exitCode != 0 {
                runner.appendLine("exit \(result.exitCode)")
            }
        }
    }
}

private struct TerminalLinesView: View {
    let lines: [String]

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 2) {
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 2)
            }
        }
    }
}
