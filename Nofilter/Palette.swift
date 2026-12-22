import SwiftUI
import UIKit

/// The one accent from the design spec (§1): deep teal, light #0F766E /
/// dark #2DD4BF. Defined in code so the exact hex holds everywhere
/// (verdicts, links, controls, scan line) regardless of catalog compilation.
enum Palette {
    static let accent = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0x2D / 255.0, green: 0xD4 / 255.0, blue: 0xBF / 255.0, alpha: 1)
            : UIColor(red: 0x0F / 255.0, green: 0x76 / 255.0, blue: 0x6E / 255.0, alpha: 1)
    })
}
