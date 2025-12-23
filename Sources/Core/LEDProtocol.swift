import Foundation

/// Unified Protocol for BLEDDM / BLEDOM / Lotus Lantern Controllers
/// Supports dual-protocol routing: 9-byte (Long) and Legacy (Short)
struct LEDProtocol {
    enum ProtocolPath {
        case long   // Standard 9-byte 7E ... EF
        case short  // Legacy vendor-specific (CC / 56 / etc)
    }

    // MARK: - Enums

    enum CommandType: UInt8 {
        case power = 0x04
        case brightness = 0x01
        case speed = 0x02
        case color = 0x05
    }
    
    enum Effect: UInt8 {
        case smoothRainbow = 0x25
        case sevenColorPulse = 0x26
        case redPulse = 0x27
        case greenPulse = 0x28
        case bluePulse = 0x29
        case yellowPulse = 0x2A
        case cyanPulse = 0x2B
        case purplePulse = 0x2C
        case whitePulse = 0x2D
        case redGreenFlow = 0x2E
        case redBlueFlow = 0x2F
        case greenBlueFlow = 0x30
        case sevenColorStrobe = 0x31
        case redStrobe = 0x32
        case greenStrobe = 0x33
        case blueStrobe = 0x34
        case yellowStrobe = 0x35
        case cyanStrobe = 0x36
        case purpleStrobe = 0x37
        case whiteStrobe = 0x38
        case fire = 0x3C
    }

    enum ProtocolVariant: Int, CaseIterable {
        case a = 0 // LinuxThings / Verified Primary (F0)
        case b = 1 // BLEDOM legacy (01 FF)
        case c = 2 // ELK specific (04 04)
        case d = 3 // Simple power variant
    }

    // MARK: - Power

    static func power(on: Bool, variant: ProtocolVariant) -> [UInt8] {
        switch variant {
        case .a:
            // ON: 7E 00 04 F0 00 01 FF 00 EF
            // OFF: 7E 00 04 00 00 00 FF 00 EF
            return on
                ? [0x7E, 0x00, 0x04, 0xF0, 0x00, 0x01, 0xFF, 0x00, 0xEF]
                : [0x7E, 0x00, 0x04, 0x00, 0x00, 0x00, 0xFF, 0x00, 0xEF]

        case .b:
            // ON: 7E 00 04 01 FF 00 00 00 EF
            return on
                ? [0x7E, 0x00, 0x04, 0x01, 0xFF, 0x00, 0x00, 0x00, 0xEF]
                : [0x7E, 0x00, 0x04, 0x00, 0x00, 0x00, 0xFF, 0x00, 0xEF]

        case .c:
            // ON: 7E 04 04 01 00 00 FF 00 EF
            return on
                ? [0x7E, 0x04, 0x04, 0x01, 0x00, 0x00, 0xFF, 0x00, 0xEF]
                : [0x7E, 0x00, 0x04, 0x00, 0x00, 0x00, 0xFF, 0x00, 0xEF]

        case .d:
            // ON: 7E 00 01 FF 00 00 00 00 EF
            // OFF: 7E 00 01 00 00 00 00 00 EF
            return on
                ? [0x7E, 0x00, 0x01, 0xFF, 0x00, 0x00, 0x00, 0x00, 0xEF]
                : [0x7E, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xEF]
        }
    }

    // MARK: - Color

    static func color(
        r: Int,
        g: Int,
        b: Int,
        variant: ProtocolVariant,
        isGRB: Bool = false
    ) -> [UInt8] {

        let rVal = UInt8(clamping: r)
        let gVal = UInt8(clamping: g)
        let bVal = UInt8(clamping: b)

        // Exact 9-byte packet: 7E 00 05 03 R G B 00 EF
        if isGRB {
            return [0x7E, 0x00, 0x05, 0x03, gVal, rVal, bVal, 0x00, 0xEF]
        } else {
            return [0x7E, 0x00, 0x05, 0x03, rVal, gVal, bVal, 0x00, 0xEF]
        }
    }

    // MARK: - Brightness

    static func brightness(_ value: Int, variant: ProtocolVariant) -> [UInt8] {
        let val = UInt8(clamping: value)

        switch variant {
        case .b:
            // 7E 00 01 ZZ FF 00 00 00 EF
            return [0x7E, 0x00, 0x01, val, 0xFF, 0x00, 0x00, 0x00, 0xEF]

        default:
            // 7E 00 01 ZZ 00 00 00 00 EF
            return [0x7E, 0x00, 0x01, val, 0x00, 0x00, 0x00, 0x00, 0xEF]
        }
    }

    static func speed(_ value: Int) -> [UInt8] {
        let val = UInt8(clamping: value)
        // 7E 00 02 SS 00 00 00 00 EF
        return [0x7E, 0x00, 0x02, val, 0x00, 0x00, 0x00, 0x00, 0xEF]
    }
    
    // MARK: - Legacy Effect Protocol (Legacy-Only Short Packets)
    // These packets use CC (Effects) and 56 (Music) headers.
    // They are typically 3-6 bytes long and do NOT use 7E/EF framing.
    struct LegacyEffect {
        /// Selects a dynamic effect using the CC protocol
        static func select(_ id: UInt8) -> [UInt8] {
            // Pattern: CC 23 [ID]
            return [0xCC, 0x23, id]
        }
        
        /// Activates Hardware Music Synchronization
        static func music() -> [UInt8] {
            // Pattern: 56 FF 01
            return [0x56, 0xFF, 0x01]
        }
        
        /// Activates Hardware Microphone Synchronization
        static func microphone() -> [UInt8] {
            // Pattern: 56 FF 02
            return [0x56, 0xFF, 0x02]
        }
    }
}
