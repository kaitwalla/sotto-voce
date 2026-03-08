//
//  ColorTheme.swift
//  SottoVoce
//
//  Color theme definitions for waveform and record button
//

import UIKit

enum ColorTheme: String, Codable, CaseIterable {
    case rainbow
    case red
    case orange
    case yellow
    case green
    case blue
    case indigo
    case violet

    var displayName: String {
        switch self {
        case .rainbow: return "Rainbow"
        case .red: return "Red"
        case .orange: return "Orange"
        case .yellow: return "Yellow"
        case .green: return "Green"
        case .blue: return "Blue"
        case .indigo: return "Indigo"
        case .violet: return "Violet"
        }
    }

    /// Primary hue value for single-color themes
    private var primaryHue: CGFloat {
        switch self {
        case .rainbow: return 0.0 // Not used for rainbow
        case .red: return 0.0
        case .orange: return 0.083
        case .yellow: return 0.167
        case .green: return 0.333
        case .blue: return 0.583
        case .indigo: return 0.667
        case .violet: return 0.75
        }
    }

    /// Returns an array of colors for the waveform (8 colors for 8 lines)
    var waveformColors: [UIColor] {
        switch self {
        case .rainbow:
            // Full spectrum gradient across all 8 lines (0.0 to ~1.0 hue range)
            return (0..<8).map { i in
                let hue = CGFloat(i) / CGFloat(7)
                return UIColor(hue: hue, saturation: 0.8, brightness: 0.9, alpha: 0.75)
            }

        case .red, .orange, .yellow, .green, .blue, .indigo, .violet:
            // Single color theme: vary brightness/saturation for visual interest
            let baseHue = primaryHue
            return (0..<8).map { i in
                let variation = CGFloat(i) / CGFloat(7)
                // Vary brightness from 0.7 to 1.0
                let brightness = 0.7 + (variation * 0.3)
                // Vary saturation slightly from 0.65 to 0.9
                let saturation = 0.65 + (variation * 0.25)
                return UIColor(hue: baseHue, saturation: saturation, brightness: brightness, alpha: 0.75)
            }
        }
    }

    /// Whether the record button should use a gradient
    var recordButtonUsesGradient: Bool {
        return self == .rainbow
    }

    /// Gradient colors for the record button icon (if using gradient)
    /// Adapts to light/dark mode: darker colors in light mode, lighter in dark mode
    var recordButtonIconGradientColors: [UIColor] {
        guard recordButtonUsesGradient else { return [] }

        // Detect current interface style
        let isDarkMode = UITraitCollection.current.userInterfaceStyle == .dark

        // Rainbow gradient: ROYGBIV
        // Light mode: darker, more saturated colors (brightness 0.6-0.7)
        // Dark mode: lighter, vibrant colors (brightness 0.85-0.95)
        let brightness: CGFloat = isDarkMode ? 0.9 : 0.65
        let saturation: CGFloat = isDarkMode ? 0.75 : 0.9

        return [
            UIColor(hue: 0.0, saturation: saturation, brightness: brightness, alpha: 1.0),    // Red
            UIColor(hue: 0.083, saturation: saturation, brightness: brightness, alpha: 1.0),  // Orange
            UIColor(hue: 0.167, saturation: saturation, brightness: brightness, alpha: 1.0),  // Yellow
            UIColor(hue: 0.333, saturation: saturation, brightness: brightness, alpha: 1.0),  // Green
            UIColor(hue: 0.583, saturation: saturation, brightness: brightness, alpha: 1.0),  // Blue
            UIColor(hue: 0.667, saturation: saturation, brightness: brightness, alpha: 1.0),  // Indigo
            UIColor(hue: 0.75, saturation: saturation, brightness: brightness, alpha: 1.0)    // Violet
        ]
    }

    /// Returns the primary color for the record button icon (solid color themes)
    /// Adapts to light/dark mode: darker colors in light mode, lighter in dark mode
    var recordButtonIconColor: UIColor {
        let isDarkMode = UITraitCollection.current.userInterfaceStyle == .dark
        let brightness: CGFloat = isDarkMode ? 0.9 : 0.65
        let saturation: CGFloat = isDarkMode ? 0.75 : 0.9

        switch self {
        case .rainbow:
            // For rainbow, return red (will be replaced by gradient)
            return UIColor(hue: 0.0, saturation: saturation, brightness: brightness, alpha: 1.0)

        case .red, .orange, .yellow, .green, .blue, .indigo, .violet:
            return UIColor(hue: primaryHue, saturation: saturation, brightness: brightness, alpha: 1.0)
        }
    }

    /// Returns the color for the stop button (shown while recording)
    /// Adapts to light/dark mode for consistency
    var stopButtonColor: UIColor {
        let isDarkMode = UITraitCollection.current.userInterfaceStyle == .dark
        let brightness: CGFloat = isDarkMode ? 0.8 : 0.6
        let saturation: CGFloat = 0.9

        switch self {
        case .rainbow:
            // Use red for rainbow theme
            return UIColor(hue: 0.0, saturation: saturation, brightness: brightness, alpha: 1.0)

        case .red, .orange, .yellow, .green, .blue, .indigo, .violet:
            // Use a darker version of the primary color
            return UIColor(hue: primaryHue, saturation: saturation, brightness: brightness, alpha: 1.0)
        }
    }
}
