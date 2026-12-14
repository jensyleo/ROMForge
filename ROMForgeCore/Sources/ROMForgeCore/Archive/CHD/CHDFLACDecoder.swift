// ROMForge — a native ROM collection manager for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation

public enum CHDFLACError: Error, Equatable {
    case malformed
    case unsupported
}

/// A small FLAC decoder for the headerless stream a `cdfl` CHD hunk starts with:
/// 16-bit stereo frames back to back (no `fLaC` marker, no STREAMINFO), followed by
/// the zlib-compressed subcode. Written in Swift so reading audio tracks needs no
/// extra system library. Covers every subframe type libFLAC's encoder produces
/// (constant, verbatim, fixed, LPC) and all three stereo decorrelation modes.
enum CHDFLACDecoder {
    private struct BitReader {
        let bytes: [UInt8]
        var position = 0 // in bits

        init(_ bytes: [UInt8]) { self.bytes = bytes }

        var bytePosition: Int { (position + 7) / 8 }

        mutating func bits(_ count: Int) throws -> UInt32 {
            guard count >= 0, count <= 32, position + count <= bytes.count * 8 else { throw CHDFLACError.malformed }
            var value: UInt64 = 0
            var remaining = count
            while remaining > 0 {
                let byte = UInt64(bytes[position >> 3])
                let used = position & 7
                let take = min(8 - used, remaining)
                let chunk = (byte >> UInt64(8 - used - take)) & ((1 << UInt64(take)) - 1)
                value = (value << UInt64(take)) | chunk
                position += take
                remaining -= take
            }
            return UInt32(value)
        }

        mutating func signed(_ count: Int) throws -> Int32 {
            guard count > 0 else { return 0 }
            let raw = try bits(count)
            if count == 32 { return Int32(bitPattern: raw) }
            return Int32(bitPattern: raw << UInt32(32 - count)) >> Int32(32 - count)
        }

        mutating func unary() throws -> Int {
            var count = 0
            while try bits(1) == 0 {
                count += 1
                if count > 1 << 24 { throw CHDFLACError.malformed }
            }
            return count
        }

        mutating func alignToByte() { position = (position + 7) & ~7 }
    }

    /// Decodes `sampleCount` stereo samples; returns them interleaved (L, R, L, R…) and the
    /// number of bytes the FLAC frames used, which is where the subcode data begins.
    static func decode(_ data: [UInt8], sampleCount: Int) throws -> (samples: [Int32], consumedBytes: Int) {
        var reader = BitReader(data)
        var output: [Int32] = []
        output.reserveCapacity(sampleCount * 2)
        while output.count < sampleCount * 2 {
            reader.alignToByte()
            let channels = try decodeFrame(&reader)
            guard channels.count == 2, !channels[0].isEmpty else { throw CHDFLACError.unsupported }
            for i in 0..<channels[0].count {
                output.append(channels[0][i])
                output.append(channels[1][i])
            }
        }
        guard output.count == sampleCount * 2 else { throw CHDFLACError.malformed }
        return (output, reader.bytePosition)
    }

    private static func decodeFrame(_ reader: inout BitReader) throws -> [[Int32]] {
        guard try reader.bits(14) == 0x3FFE else { throw CHDFLACError.malformed }
        _ = try reader.bits(2) // reserved, blocking strategy
        let blockSizeCode = Int(try reader.bits(4))
        let sampleRateCode = Int(try reader.bits(4))
        let assignment = Int(try reader.bits(4))
        let sampleSizeCode = Int(try reader.bits(3))
        _ = try reader.bits(1)

        // UTF-8 coded frame/sample number: skip it.
        let lead = try reader.bits(8)
        var continuation = 0
        if lead & 0x80 != 0 {
            var mask: UInt32 = 0x40
            while lead & mask != 0 { continuation += 1; mask >>= 1 }
        }
        for _ in 0..<continuation { _ = try reader.bits(8) }

        let blockSize: Int
        switch blockSizeCode {
        case 1: blockSize = 192
        case 2...5: blockSize = 576 << (blockSizeCode - 2)
        case 6: blockSize = Int(try reader.bits(8)) + 1
        case 7: blockSize = Int(try reader.bits(16)) + 1
        case 8...15: blockSize = 256 << (blockSizeCode - 8)
        default: throw CHDFLACError.malformed
        }
        switch sampleRateCode {
        case 12: _ = try reader.bits(8)
        case 13, 14: _ = try reader.bits(16)
        default: break
        }
        _ = try reader.bits(8) // header CRC-8

        // Only 16-bit audio (code 4, or 0 = "see STREAMINFO", which CD audio always is).
        guard sampleSizeCode == 4 || sampleSizeCode == 0 else { throw CHDFLACError.unsupported }

        let channelCount = assignment < 8 ? assignment + 1 : 2
        var channels: [[Int32]] = []
        for channel in 0..<channelCount {
            var bps = 16
            if (assignment == 8 && channel == 1) || (assignment == 9 && channel == 0) || (assignment == 10 && channel == 1) { bps += 1 }
            channels.append(try decodeSubframe(&reader, blockSize: blockSize, bitsPerSample: bps))
        }
        reader.alignToByte()
        _ = try reader.bits(16) // frame CRC-16

        switch assignment {
        case 8: // left + side
            for i in 0..<blockSize { channels[1][i] = channels[0][i] &- channels[1][i] }
        case 9: // side + right
            for i in 0..<blockSize { channels[0][i] = channels[0][i] &+ channels[1][i] }
        case 10: // mid + side
            for i in 0..<blockSize {
                let side = channels[1][i]
                let mid = (channels[0][i] << 1) | (side & 1)
                channels[0][i] = (mid &+ side) >> 1
                channels[1][i] = (mid &- side) >> 1
            }
        default: break
        }
        return channels
    }

    private static func decodeSubframe(_ reader: inout BitReader, blockSize: Int, bitsPerSample: Int) throws -> [Int32] {
        _ = try reader.bits(1)
        let type = Int(try reader.bits(6))
        var wasted = 0
        if try reader.bits(1) == 1 { wasted = try reader.unary() + 1 }
        let bps = bitsPerSample - wasted
        guard bps > 0 else { throw CHDFLACError.malformed }

        var samples = [Int32](repeating: 0, count: blockSize)
        switch type {
        case 0:
            let value = try reader.signed(bps)
            for i in 0..<blockSize { samples[i] = value }
        case 1:
            for i in 0..<blockSize { samples[i] = try reader.signed(bps) }
        case 8...12:
            let order = type - 8
            guard order <= blockSize else { throw CHDFLACError.malformed }
            for i in 0..<order { samples[i] = try reader.signed(bps) }
            try readResidual(&reader, samples: &samples, order: order, blockSize: blockSize)
            applyFixed(&samples, order: order)
        case 32...63:
            let order = type - 31
            guard order <= blockSize else { throw CHDFLACError.malformed }
            for i in 0..<order { samples[i] = try reader.signed(bps) }
            let precision = Int(try reader.bits(4)) + 1
            guard precision != 16 else { throw CHDFLACError.malformed }
            let shift = Int(try reader.signed(5))
            guard shift >= 0 else { throw CHDFLACError.unsupported }
            var coefficients: [Int64] = []
            for _ in 0..<order { coefficients.append(Int64(try reader.signed(precision))) }
            try readResidual(&reader, samples: &samples, order: order, blockSize: blockSize)
            for i in order..<blockSize {
                var sum: Int64 = 0
                for j in 0..<order { sum += coefficients[j] * Int64(samples[i - 1 - j]) }
                samples[i] = samples[i] &+ Int32(truncatingIfNeeded: sum >> Int64(shift))
            }
        default:
            throw CHDFLACError.unsupported
        }
        if wasted > 0 { for i in 0..<blockSize { samples[i] <<= Int32(wasted) } }
        return samples
    }

    /// Reads the Rice-coded residual into `samples[order...]` (still unpredicted: the
    /// caller adds the prediction afterwards).
    private static func readResidual(_ reader: inout BitReader, samples: inout [Int32], order: Int, blockSize: Int) throws {
        let method = try reader.bits(2)
        guard method < 2 else { throw CHDFLACError.malformed }
        let parameterBits = method == 0 ? 4 : 5
        let partitionOrder = Int(try reader.bits(4))
        let partitions = 1 << partitionOrder
        guard blockSize % partitions == 0, blockSize >> partitionOrder >= order else { throw CHDFLACError.malformed }
        var index = order
        for partition in 0..<partitions {
            let count = (blockSize >> partitionOrder) - (partition == 0 ? order : 0)
            let parameter = Int(try reader.bits(parameterBits))
            if parameter == (1 << parameterBits) - 1 {
                let rawBits = Int(try reader.bits(5))
                for _ in 0..<count { samples[index] = try reader.signed(rawBits); index += 1 }
            } else {
                for _ in 0..<count {
                    let quotient = try reader.unary()
                    let remainder = parameter > 0 ? Int(try reader.bits(parameter)) : 0
                    let unsigned = (quotient << parameter) | remainder
                    samples[index] = Int32(truncatingIfNeeded: (unsigned >> 1) ^ -(unsigned & 1))
                    index += 1
                }
            }
        }
    }

    private static func applyFixed(_ samples: inout [Int32], order: Int) {
        guard order > 0 else { return }
        for i in order..<samples.count {
            let prediction: Int32
            switch order {
            case 1: prediction = samples[i - 1]
            case 2: prediction = 2 &* samples[i - 1] &- samples[i - 2]
            case 3: prediction = 3 &* samples[i - 1] &- 3 &* samples[i - 2] &+ samples[i - 3]
            default: prediction = 4 &* samples[i - 1] &- 6 &* samples[i - 2] &+ 4 &* samples[i - 3] &- samples[i - 4]
            }
            samples[i] = samples[i] &+ prediction
        }
    }
}
