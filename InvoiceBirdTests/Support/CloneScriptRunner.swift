import Darwin
import Foundation

/// Runs `ci_scripts/ci_post_clone.sh` against a temp copy of the files it writes, so version tests do not
/// touch the real `Configuration/Base.xcconfig` or call Homebrew.
enum CloneScriptRunner {
    struct Result {
        var status: Int32
        var marketingVersion: String?
        var output: String
    }

    static func run(
        tag: String? = nil,
        branch: String? = nil,
        xcconfig: String = """
        MARKETING_VERSION = 1.0.0
        CURRENT_PROJECT_VERSION = 1

        """,
    ) throws -> Result {
        let root = FileManager.default.temporaryDirectory
            .appending(path: "clone-script-\(UUID().uuidString)", directoryHint: .isDirectory)
        let scripts = root.appending(path: "ci_scripts", directoryHint: .isDirectory)
        let configuration = root.appending(path: "Configuration", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: scripts, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: configuration, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let script = scripts.appending(path: "ci_post_clone.sh")
        try FileManager.default.copyItem(
            at: RepoFile.root.appending(path: "ci_scripts/ci_post_clone.sh"),
            to: script,
        )
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path())
        try xcconfig.write(to: configuration.appending(path: "Base.xcconfig"), atomically: true, encoding: .utf8)

        let stubBin = root.appending(path: "stub-bin", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: stubBin, withIntermediateDirectories: true)
        for tool in ["brew", "xcodegen"] {
            let stub = stubBin.appending(path: tool)
            try "#!/bin/zsh\nexit 0\n".write(to: stub, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: stub.path())
        }

        var environment = ProcessInfo.processInfo.environment
        // Simulator test processes often have a PATH without /usr/bin, so dirname and sed would be missing.
        environment["PATH"] = stubBin.path() + ":/usr/bin:/bin:/usr/sbin:/sbin"
        environment.removeValue(forKey: "CI_TAG")
        environment.removeValue(forKey: "CI_BRANCH")
        if let tag {
            environment["CI_TAG"] = tag
        }
        if let branch {
            environment["CI_BRANCH"] = branch
        }

        let outputURL = root.appending(path: "output.txt")
        FileManager.default.createFile(atPath: outputURL.path(), contents: nil)
        let status = try spawnZsh(script: script.path(), environment: environment, output: outputURL.path())
        let written = try String(contentsOf: configuration.appending(path: "Base.xcconfig"), encoding: .utf8)
        let version = written
            .split(separator: "\n")
            .first { $0.hasPrefix("MARKETING_VERSION = ") }
            .map { String($0.dropFirst("MARKETING_VERSION = ".count)) }
        let output = (try? String(contentsOf: outputURL, encoding: .utf8)) ?? ""
        return Result(status: status, marketingVersion: version, output: output)
    }

    private static func spawnZsh(script: String, environment: [String: String], output: String) throws -> Int32 {
        var fileActions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&fileActions)
        defer { posix_spawn_file_actions_destroy(&fileActions) }
        posix_spawn_file_actions_addopen(&fileActions, STDOUT_FILENO, output, O_WRONLY | O_CREAT | O_TRUNC, 0o644)
        posix_spawn_file_actions_adddup2(&fileActions, STDOUT_FILENO, STDERR_FILENO)

        let argv = cStringArray(["/bin/zsh", script])
        let envp = cStringArray(environment.map { "\($0.key)=\($0.value)" })
        defer {
            argv.forEach { free($0) }
            envp.forEach { free($0) }
        }

        var pid: pid_t = 0
        let spawned = posix_spawn(&pid, "/bin/zsh", &fileActions, nil, argv, envp)
        guard spawned == 0 else {
            throw CloneScriptError.spawnFailed(spawned)
        }
        var waitStatus: Int32 = 0
        waitpid(pid, &waitStatus, 0)
        return (waitStatus >> 8) & 0xFF
    }

    private static func cStringArray(_ strings: [String]) -> [UnsafeMutablePointer<CChar>?] {
        strings.map { strdup($0) } + [nil]
    }
}

enum CloneScriptError: Error {
    case spawnFailed(Int32)
}
