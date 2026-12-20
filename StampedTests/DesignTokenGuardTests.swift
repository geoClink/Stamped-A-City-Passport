//
//  DesignTokenGuardTests.swift
//  StampedTests
//
//  Keeps hard-coded design values out of the app: padding, stack spacing, corner radii,
//  symbol font sizes, frame sizes, raw colors, opacities, animation curves and raw UIKit haptics must come from `DS` (Models/Design.swift).
//  Reads the Swift sources of the app and Vision Pro folders and fails on a raw number or color,
//  naming the file and line. The allowlist below is short and says why each entry is there.
//  The PassportWidget extension isn't scanned: it doesn't compile Design.swift.
//

import XCTest
@testable import Stamped_

final class DesignTokenGuardTests: XCTestCase {

    private enum Rule: String, CaseIterable {
        case padding, spacing, radius, font, color, haptic, opacity, motion, frame
    }

    /// Path fragment → the rules it may break, and why.
    private let allowlist: [(path: String, rules: Set<Rule>, reason: String)] = [
        ("Models/Design.swift", Set(Rule.allCases), "the design system itself defines the values"),
        ("Managers/HapticManager.swift", [.haptic], "the haptics engine behind DS.Haptics"),
        ("ShareCard/", [.font], "share cards render to a fixed-size image, so their text must not scale"),
        ("History/HistoricMap.swift", [.color, .opacity, .frame], "the drawn old-map palette (paper, water, ink) is artwork"),
        ("CityExplore/CityExploreView.swift", [.color], "3D scene lighting and sky colors, not UI"),
        ("Models/CampusExtras.swift", [.color], "school colors come from data"),
        ("Tally-AVP/PastImmersiveView.swift", [.color], "RealityKit material color in the immersive space"),
    ]

    /// Line fragment → the rule it may break, and why.
    private let lineAllowlist: [(fragment: String, rule: Rule, reason: String)] = [
        (".easeInOut(duration: duration)", .motion, "map camera flights: the length comes from the distance flown"),
        (".linear(duration: step)", .motion, "map camera flights: the length comes from the distance flown"),
    ]

    private static let number = #"(?<![\w.])-?\d+(?:\.\d+)?(?![\w.])"#
    /// Opacity: only see-through levels count; 0 and 1 (hidden, shown) stay plain numbers.
    private static let fraction = #"(?<![\w.])0?\.\d*[1-9]\d*(?![\w.])"#

    private let patterns: [Rule: NSRegularExpression] = {
        func re(_ s: String) -> NSRegularExpression { try! NSRegularExpression(pattern: s) }
        return [
            .padding: re(#"\.padding\(([^()]*)\)"#),
            .opacity: re(#"\.opacity\(([^()]*)\)"#),
            .frame: re(#"\.frame\(([^()]*(?:\([^()]*\)[^()]*)*)\)"#),
            .spacing: re(#"\bspacing:\s*([^,){]+)"#),
            .radius: re(#"(?:cornerRadius:\s*([^,)]+)|\.cornerRadius\(([^()]*)\))"#),
            .font: re(#"\.font\(\.system\(size:\s*\d"#),
            .color: re(#"\b(?:UI|CG)?Color\((?:red|white):"#),
            .haptic: re(#"UI(?:Impact|Notification|Selection)FeedbackGenerator"#),
            .motion: re(#"withAnimation\s*\{|(?<!timingFunction: )(?<![\w.])\.(?:spring|easeIn|easeOut|easeInOut|linear|snappy|bouncy|smooth|interpolatingSpring|interactiveSpring)\b"#),
        ]
    }()

    func testNoHardCodedDesignValues() throws {
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let folders = ["Stamped! A City Passport", "Tally-AVP"].map { repo.appendingPathComponent($0) }
        let numberRE = try NSRegularExpression(pattern: Self.number)
        let fractionRE = try NSRegularExpression(pattern: Self.fraction)
        var problems: [String] = []
        var scanned = 0

        // The simulator may not be allowed to read the Mac's Documents folder (macOS privacy),
        // like MacToolbarStyleTests. Then skip; scripts/check_design_tokens.py runs the same
        // check on the Mac.
        do {
            let listing = try FileManager.default.contentsOfDirectory(atPath: folders[0].path)
            if listing.isEmpty { throw CocoaError(.fileReadNoPermission) }
        } catch {
            throw XCTSkip("Can't read the app's sources at \(folders[0].path); run scripts/check_design_tokens.py instead")
        }

        for folder in folders {
            guard let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil) else { continue }
            for case let url as URL in files where url.pathExtension == "swift" {
                let path = url.path.replacingOccurrences(of: repo.path + "/", with: "")
                let allowed = allowlist.filter { path.contains($0.path) }.reduce(into: Set<Rule>()) { $0.formUnion($1.rules) }
                let source = try String(contentsOf: url, encoding: .utf8)
                scanned += 1
                for (index, line) in source.components(separatedBy: "\n").enumerated() {
                    let trimmed = line.trimmingCharacters(in: .whitespaces)
                    if trimmed.hasPrefix("//") { continue }
                    let range = NSRange(line.startIndex..., in: line)
                    for (rule, re) in patterns where !allowed.contains(rule)
                        && !lineAllowlist.contains(where: { $0.rule == rule && line.contains($0.fragment) }) {
                        for match in re.matches(in: line, range: range) {
                            if [.font, .color, .haptic, .motion].contains(rule) {
                                problems.append("\(path):\(index + 1) \(rule.rawValue): \(trimmed)")
                                continue
                            }
                            // padding / spacing / radius / opacity / frame: a bare number in the arguments, unless it
                            // multiplies or divides a token (DS.Space.section * 1.5)
                            for group in 1..<match.numberOfRanges {
                                guard let r = Range(match.range(at: group), in: line) else { continue }
                                let args = String(line[r])
                                let nsArgs = NSRange(args.startIndex..., in: args)
                                for n in (rule == .opacity ? fractionRE : numberRE).matches(in: args, range: nsArgs) {
                                    let before = args[..<Range(n.range, in: args)!.lowerBound]
                                        .trimmingCharacters(in: .whitespaces)
                                    if before.hasSuffix("*") || before.hasSuffix("/") { continue }
                                    // A zero frame (collapsed, hidden) is logic, not a size
                                    if rule == .frame, let r = Range(n.range, in: args), Double(args[r]) == 0 { continue }
                                    problems.append("\(path):\(index + 1) \(rule.rawValue): \(trimmed)")
                                }
                            }
                        }
                    }
                }
            }
        }

        XCTAssertGreaterThan(scanned, 100, "Found too few of the app's sources next to StampedTests")
        XCTAssertTrue(problems.isEmpty,
                      "Use DS tokens (Models/Design.swift) instead of hard-coded values:\n" + problems.joined(separator: "\n"))
    }

    /// DS.Haptics.play hands off to HapticManager; it once called itself and crashed on the first tap
    @MainActor
    func testHapticsPlayReturns() {
        DS.Haptics.play(.tap)
    }
}
