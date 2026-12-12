#!/usr/bin/env swift
// Stop hook: if a test of a business rule (CART-6, WISH-2…) changed since the last commit,
// Claude may stop only after the user has agreed.
import Foundation

// Runs a command and returns what it prints.
func run(_ arguments: String...) -> String {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = arguments
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    try? process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return String(decoding: data, as: UTF8.self)
}

// Splits a test file into its tests: each one starts at a line beginning with @Test.
func tests(in source: String) -> [String] {
    var tests: [String] = []
    for line in source.components(separatedBy: "\n") {
        if line.hasPrefix("@Test(") { tests.append("") }
        if !tests.isEmpty { tests[tests.count - 1] += line + "\n" }
    }
    return tests.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
}

// The rule a test checks, read from its name: @Test("CART-6 …") gives CART-6.
func rule(of test: String) -> String? {
    guard let match = test.firstMatch(of: #/@Test\("([A-Z]+-[0-9]+)/#) else { return nil }
    return String(match.1)
}

// What Claude Code sends on standard input.
let input = FileHandle.standardInput.readDataToEndOfFile()
let json = (try? JSONSerialization.jsonObject(with: input)) as? [String: Any] ?? [:]
let session = json["session_id"] as? String ?? "unknown"
let project = ProcessInfo.processInfo.environment["CLAUDE_PROJECT_DIR"] ?? "."
FileManager.default.changeCurrentDirectoryPath(project)

// For each test file changed since the last commit, the rule tests that no longer exist as they were.
var changedRules: Set<String> = []
let files = run("git", "diff", "--name-only", "HEAD", "--", "Packages/*/Tests/*.swift")
for file in files.split(separator: "\n").map(String.init) {
    let before = tests(in: run("git", "show", "HEAD:\(file)"))
    let after = Set(tests(in: (try? String(contentsOfFile: file, encoding: .utf8)) ?? ""))
    for test in before where !after.contains(test) {
        if let rule = rule(of: test) { changedRules.insert("\(rule) in \(file)") }
    }
}

// Each rule is reported once per session, so Claude can stop after asking.
let seenFile = "\(project)/.claude/rules-flagged/\(session)"
let seen = Set(((try? String(contentsOfFile: seenFile, encoding: .utf8)) ?? "").split(separator: "\n").map(String.init))
let newRules = changedRules.subtracting(seen).sorted()
if newRules.isEmpty { exit(0) }

try? FileManager.default.createDirectory(atPath: "\(project)/.claude/rules-flagged", withIntermediateDirectories: true)
try? (seen.union(newRules).sorted().joined(separator: "\n") + "\n").write(toFile: seenFile, atomically: true, encoding: .utf8)
let time = Date().formatted(date: .omitted, time: .standard)
let logLine = "\(time) blocked: \(newRules.joined(separator: "; "))\n"
if let log = FileHandle(forWritingAtPath: "\(project)/.claude/rules.log") {
    log.seekToEndOfFile(); log.write(Data(logLine.utf8)); log.closeFile()
} else {
    try? logLine.write(toFile: "\(project)/.claude/rules.log", atomically: true, encoding: .utf8)
}

// The message Claude receives. Facts, not orders.
var message = "The tests of these business rules differ from the last commit:\n"
for rule in newRules { message += "- \(rule)\n" }
message += "In this project, a rule's tests encode the specification in Documentation/Features. "
message += "They change only after the user agrees. The user hasn't agreed to these changes yet.\n"
FileHandle.standardError.write(Data(message.utf8))
exit(2)
