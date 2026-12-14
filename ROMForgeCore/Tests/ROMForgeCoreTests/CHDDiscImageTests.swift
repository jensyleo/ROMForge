// ROMForge — a native ROM collection manager for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import CryptoKit
import Foundation
import Testing
@testable import ROMForgeCore

@Suite("CHDDiscImage")
struct CHDDiscImageTests {
    /// 2352 stereo samples encoded by libFLAC (`flac -8 -b 1176`), with the `fLaC` marker and metadata
    /// blocks removed — the same headerless stream a `cdfl` CHD hunk starts with.
    private static let flacBody: [UInt8] = {
        let hex =
        "fff879a8000497264e08ce0ca4104413801632184219a41a59a4320b0fc148d0f5f85c44390028958bd8978288848492" +
        "13650c6b1a7dd93a41c435b22d2289246919ede7359444a40b2d222640a20b0485909cbd6c9614121082422c168b2622" +
        "9422b2be369b724b40a84be237a66a3926d103a87a35c48940491104d2c9e2e8912448942625a025101050211015217a" +
        "4fa17144929132d65642c85696e633e0f71e49c964d2f49c2d1492a9b236d3d24442241104588294222904250456a2d1" +
        "a492161044822482d2ccb478a72a3e719a99a4ac45c57f33869b696e17ead728584441411058a4bb54a2424241421228" +
        "45111048441114249cd0d1afe0bc4446213f57d4aa4e9ef0f79ff85644289656a65651444d16d1665221112020844120" +
        "85a14c45b04b114882745cb288904488448bf9b1ac3234d73277b4fa26a122d309ce3db9ec84ca128895128442901240" +
        "8a2846535918909088842108a1094a22b12489a2cf46f9984f0b1505a96edff353d236d66eeb81644414445649d4a524" +
        "288944522d108284204161014845ad2dc54454294597509c224b164ff1a33399b11d296bb91aae489924d7bfa1c54222" +
        "0508828290a442c509112128a649ac49408908205088a2f51e5355ab73f677d442d12c5ee41cf1db5d94d2d92d851120" +
        "88284448bba46a4512089102a0826441640a0884416453487d335169128891e13348d5bdc47f20ffa1dfd91befe7f7df" +
        "fc23fdbbfe85bf242f7de7b62292988657bbeade33d77d90601dc30832ee2043bd618e91241ed023477084157d2e7899" +
        "5884fd145313451d66c00c0b06b365064b0e6ef1c6c576742f710993089cace8a1f67915e93bc9bfdad78ab11e7f795a" +
        "02ec34b29565318b5e8d39104944a7395ceae6e48c0600576b0d3d0282214cdb9d672435c753e9c2c293f42980a82d68" +
        "496d9b2b5cd48c5075e35f08ba289035453c26f17cce8add47e66cd7abb557d0b75279aa24348b639f550af6fd527eb8" +
        "e427914330ece1a9aa28b8d5b89b26df92639d10c310de91c53871898fcb26642657650eb8328d3a4900eb5dbc6df099" +
        "e0cd2584ecc4ad670d9641755014428ead901c486eabf3021c25151097d2144a6a3d32e3ea6c2d95ff16795f9a9d7d6a" +
        "b5f2cc8be716278cd882dd75a47cc524421ad12e67b933f92c92a299edd33d3eda5702bc8768043f1429f3e4d1bb7274" +
        "c956a1f62f277ef683260ec535956ae9c770561dac7af2eb2ce33c8a599506a37b7d75ba4929072cbb2d66fa94e81b54" +
        "30aec95b46164a359b06770d0092fd1dae8ed208db4d754493bdb160679982545be7b0f81cd48ae04567465c7347bbf2" +
        "2a6a71736f9b1a70af2d3508eba695900ac44536bcb5be8a61347b75f56acbe77e94480dfc98cbd151dfd92ccd847603" +
        "75c41e6dc3c7e87cd3c0b2112595dde113096b14ddbe5ee9b135609d269f7441cfc707a742d1c2ef70bc6de7935b1b8b" +
        "91a951288421c4bfb98c9650f940f146efd4ee4df01c04f0d5be221910c890b47d16b195f24558f89f357c521fdebb70" +
        "52d08b67cb199d411c14586a376a24a76a31f66e92d5ad7adfb3c7c960a7b9558d9d5993933756d1d7d1ccf27b7512f9" +
        "604935bd8b2c14bd421c97d2896bd217246ebbd65fe562476cb47553868d1346cdf77b76c1d76578c1d04c360aaf1562" +
        "bd9f88ad4d6a104ca17c5f7089aaadd46ea22bad6d9f8354284901bf756a3564dbee25cc0c7262c19122a4db608c6bbc" +
        "57ec0d604f8adb6eb3323135c3227b0dc96b5d6ed669cb4688a7a5851782a2d0e56430f3d33079165b63989bf1ec0a65" +
        "9d3781250c12e282755e3962fe4fafe37f8abc95826e8568d9f242dbe9ddcb4122101b37999b62877350c5fa952166a4" +
        "e1b07725d3315bb768539d5ac86baaaddb16fd734dcb3445958236d4e8c887144537e9b1a7148f0bf57c6321439cb2cd" +
        "976c22e7aa8e66e5ef21c74d4dc900bca7afdac11bfb1d7bcda937b3cb6b8f14910739f1fae10e6188146065e0df2cdc" +
        "2cd9290467b216baaee0a8a6444d279cd5097dacd1b3c9cb8916a7ac4f1c276dc05e33fc16ab4092bb8468e39ce46c92" +
        "49a87274160324242bd53618ae0a0dbcc1bf9a1f7158904553f633902b09626e50bfd2e21b76224d93f4b41d3240fbc6" +
        "b36a10d774c59717f86ed1e8599b9426fccd5baa521114b3ce423618cd67f5008c58b50f622ad290c387474f28826f2f" +
        "a170999bc881d77c9342c328fe86d7b6779d4e88d3a1ab81bac3f497e725cf238ff3c49fddd78257b8f8fa84a74440e4" +
        "ed55e9cd2942ca61cb22a4b0a63d9c758bc1e2418ba23e6867a531d01b6e36b10c4651683b29cc4e8bbcdcce41cc3c39" +
        "3525703c20e35a6c028f2d27885127228daa10c6658a032a87ad8ed73b6b3313a9752a9f7f4bfd4c0c38a234fe313d3c" +
        "ee1195ad496d1f558da54c3dcfdd747238c53d4b4de62e36f07f1f3a595335a291e54830c95c4f8c9e9038ee6c88f7fc" +
        "6dec065c9f3625178eaf162c15c663ee5f19d790eb69fce8b10ae2f1b23c6bfb8114c61f12c8b1b8962a9bdf229f95d7" +
        "4a8e8fb3104ba4458c4c62466097708ac6edeceebc13e71ce32456ed3f84d7c84f44194f2d8535ab58703b3ec21160ab" +
        "8f4f40a0de13e729376d0acd69ccff6bc5e15921e5495fa6b95e38b6e4c49c3ae64dfb862ad32e7898953dc78eb09814" +
        "142ed0c246fd85dd93330c143a7b95124445d64c1132783639b2e88c24e9a8e5d62252e6d23eb0961d22c44a5cc2a9cf" +
        "43a174951b388e91419620ef231edf09f6faef4655387e2a8da08479fff879a80104974d4e0d7c0e4d0eee0f3a0f110e" +
        "620d260b67a4320b01c787c106f8fc243a002636c63707a8cb1744bd54b20a4482c9356f54c844821082410920528228" +
        "2450222c44bfd0c9d10a2208a22969e46627da8d9631d067e9d90498849647a1c69b46855116c4474168240881104121" +
        "10589a46a2c912421442b10b889102c81244aa371e3cf9e159497776c4f0996534d038707b8e894408b11164a642a124" +
        "424916b55a8510410442041048888b29928a2c45a64fdadc894821244aa36836d19f5cf137efd7442448250a3139bf43" +
        "259105890891442290210a100888508997e4f896122110890b0b8aa4c22d2bbf0fc31db32d04d094c4e77be279596647" +
        "0d66a5882c804148042b1126a449302289121324b4844422080848409413a3a7b2e5a4b5f5de8991624bca18d31b1993" +
        "3c97889d8b4d52248284852a58cb9916421090209084885604a410a80a170b23daf89889088908b17dc68d7326ac6b6c" +
        "34c753412c428a90d471d7c94a914e89702241080884240a25e48ea24a08845205688b21441141224ba668cd075d25c2" +
        "4e5bf4ecaa5ab79b1cc3a8c490a2205e22e16a44889110b45d5e4588421082084210a225593113842689d739ab413122" +
        "222ea7071e7efb21aa7c38d53244244825c47fe75c508908a0b1212c14420888102820b224f4ed7211160450a08c49a2" +
        "7849a113d34c386c7b7cb12a213a6b39d3a2eacd39b4da1118412b078a844d4243312b7093e0481822750f4c06a902a1" +
        "2111505885253809dfdfd67acfb4fc81443b85101fe3408dd856b757d3773610e6c5105d8732fa487184ade0d4906c43" +
        "7f0f85ac44d34e3e62231ced7a9147644846258dce4449c27e6d7c3b3221be602d19132b396c8855fd5568332b0b75e9" +
        "e11b5726a9c4210e1bace19b5ed9ef2d5f7b63dc9eb167f6385e0954c7bbeb7c86208c149741409878bf0afc21e4c410" +
        "8ad0e3ba24127aed3643077b58a51304411b217167e93251e1860a8b6d5710170860a474c3f8ea93c577762d53612b85" +
        "a20326c6538e6d15c635aae276a9e4c54cd728a7a29a6af1add10b9dc41d6d943d8359adeb0f1856301582de24ed8fb8" +
        "9d44d6f74c352cdcc9def816fa78fba38cc71f48648ffa34b3bd1e69e29e868a52f3c86484235cf3c0d3da4330d0594c" +
        "7eeca32a3454251c3f7d12c49891a4e6e5126aa9857912c0fec2a5b73a0487cc48bf32068b1027447e98e5d916092110" +
        "16540f0953abdbaf691cf47d7c4c13dcfcc9330fa2897b825a76840b1065d96b3c2bbf80813f6a1ef4eb7ad99c49c56d" +
        "d1f72a6fb6d58bd891e0b3ebb49b871c2125d9413c0428c6a05b3592a1eea3094d21dcc867c5be4311eedac812efe7f7" +
        "d70d259c24fe054246a1b388caa8d2504814a08e224485987f3e180570a4254da94dfd4cdee40d29510a6ada60112baa" +
        "7a5bf148b08d59ead2cd41158311881ac4c078509148571bba0350bf20e49d709cf408dcff043669ba9304489bb2df10" +
        "f4d3b4c4f0487c951109e1688a83554353cc3a5c59c9c7eb85268e33b3d85fc5a18163ff47a762ce167179975aaaac2b" +
        "0cb5964b7a3d834aaeba2328f3a85ea5bb2c660a3c8083cc1867696a5a04be0f0f458c6e79a8c13b2bda595d50bc6919" +
        "369e68c99512404e82c1ced3ee48c9f2a216c799f7425351587e6aa93de9369154eae77ca5b014cb8e0bcb9b551295be" +
        "fed69164b140e84ba364675c2011922854d5d8f883edcfd45847d7fb0993cb26473fcaa51a740cda2b2f1de206c3a8b3" +
        "2219cef7266f816bb7932122480acc974d1d7a3604448ea9ada21ef267fbe25a41fa4b01cc81a71a53d75f218d71285a" +
        "a0c29f523d4b21dea3403bce69f42b5ffb072d00d253aef06948c4babe83096425284247a7e9e5c2c172c7acc4a4bd6c" +
        "e4e2557b7450c6bb1f5581bca9d3b903aff7527297448d4cd6f1a9b143392bd9b58b60283bc54898d2ae1bfa051db227" +
        "8c708bb3e8164574666611953e65c860db2cfb9624ed64d65882f7498de209c2ababeb3467105b2dc76951cdc80db112" +
        "2e89dce92dc1430469a78df58eed089225a8122a45b6293c8981900b7498fae0f903e48574cdb88b26235c451189bf59" +
        "5365a1f87478804cc7df2d8f2ef51b05cbe86fc8bdcd4099f967253065513ba8d023b36dcedd4dfa43848161201eda2d" +
        "152c677cfdb6c39a2a36aef89ca485cef84aca118d540deaa2a528576ddcdcc31f7ce2dca275ff64689f10be1371b178" +
        "33081d6165972353523c5d48cc17289798112a86c2a292b4b56c6a04818c54d13630a47fb065318d10c54ca452f6debd" +
        "131228983b578b76cd9bb79115b2e4989535a72c5f3ab5b1b2d8ada57364939265ccd723ba0dc3d8f6995837e702612c" +
        "c4be9a10d521ff6bae42bf54117a9ba0c29a36a760f777859fade0883ca440a66c9d0c3a7a9ee19515aa3e99638d6c7c" +
        "b7c37be73ad6b1a8a8af6710e72609c1df776fa3090b8cd18973815ca5da50c1566515adcad905acd75f07951ea290bc" +
        "564a2f5db2e66459f43bc69f5e05e0dda2c5b5949545cbd134eda4ae632a300ab18914c4d65149dafbd53a5abd35584b" +
        "59ed276f23006061b3d2c686274b736fb975c8425b3e36145c7b5a50a4e20ee12464c95590f333f43119533f3b933644" +
        "f98c71576bd1f8b3418d9123483a86ca057215dd83468ba303981148259ca3932e05714b7c15420b6fdf50aa44e657b4" +
        "9dded465a674ba52d9585bc8350aa47f46da3c1053ed8e6ed6324d74319df2c69f4ac9b95cf3f889fa9ac23f64b0a4f5" +
        "b3a3e6ed6f73e5c92fb4c65cf329bb09014b204e2e0b34d2006da1"
        return stride(from: 0, to: hex.count, by: 2).map { i in
            let start = hex.index(hex.startIndex, offsetBy: i)
            return UInt8(hex[start ..< hex.index(start, offsetBy: 2)], radix: 16)!
        }
    }()

    @Test("the FLAC decoder reproduces the exact samples libFLAC encoded")
    func flacRoundTrip() throws {
        var seed: Int = 12345
        var expected: [Int32] = []
        for i in 0..<2352 {
            seed = (seed * 1103515245 + 12345) & 0x7fffffff
            let noise = (seed >> 16) % 200 - 100
            let t = Double(i)
            let left = Int(9000 * sin(t * 0.05) + 3000 * sin(t * 0.31)) + noise
            let right = Int(7000 * sin(t * 0.05 + 0.7) + 2000 * sin(t * 0.17)) - noise
            expected.append(Int32(left))
            expected.append(Int32(right))
        }
        let decoded = try CHDFLACDecoder.decode(Self.flacBody, sampleCount: 2352)
        #expect(decoded.samples == expected)
        #expect(decoded.consumedBytes == Self.flacBody.count)
    }

    @Test("a GD-ROM track table produces the Redump cue, byte for byte")
    func gdromCueMatchesRedump() {
        let tracks = [
            CHDTrack(number: 1, type: "MODE1_RAW", frames: 600, pad: 150, pregap: 0, pregapInFile: false),
            CHDTrack(number: 2, type: "AUDIO", frames: 44400, pad: 43487, pregap: 0, pregapInFile: false),
            CHDTrack(number: 3, type: "MODE1_RAW", frames: 504150, pad: 0, pregap: 0, pregapInFile: false),
        ]
        let plan = CHDDiscImage.plan(kind: .gdrom, tracks: tracks, baseName: "House of the Dead 2, The (USA)")
        let sha1 = Insecure.SHA1.hash(data: Data(plan.cue.utf8)).map { String(format: "%02x", $0) }.joined()
        // The hash Redump's Dreamcast DAT lists for this game's .cue.
        #expect(sha1 == "93b56a0f54b93613ac519dc3d060fdf6a4558c04")
        #expect(plan.bins.map(\.name) == [
            "House of the Dead 2, The (USA) (Track 1).bin",
            "House of the Dead 2, The (USA) (Track 2).bin",
            "House of the Dead 2, The (USA) (Track 3).bin",
        ])
        // Sizes Redump lists: track 2 keeps 150 frames of silence ahead of the audio.
        #expect(plan.bins.map(\.byteCount) == [1_058_400, 2_500_176, 1_185_760_800])
    }

    @Test("a plain CD with an in-file pregap gets INDEX 00 / INDEX 01")
    func cdPregapCue() {
        let tracks = [
            CHDTrack(number: 1, type: "MODE1_RAW", frames: 1000, pad: 0, pregap: 0, pregapInFile: false),
            CHDTrack(number: 2, type: "AUDIO", frames: 2150, pad: 0, pregap: 150, pregapInFile: true),
        ]
        let plan = CHDDiscImage.plan(kind: .cd, tracks: tracks, baseName: "Game")
        #expect(plan.cue == "FILE \"Game (Track 1).bin\" BINARY\r\n  TRACK 01 MODE1/2352\r\n    INDEX 01 00:00:00\r\nFILE \"Game (Track 2).bin\" BINARY\r\n  TRACK 02 AUDIO\r\n    INDEX 00 00:00:00\r\n    INDEX 01 00:02:00\r\n")
    }

    @Test("a file that isn't a CHD is not a disc image")
    func notACHD() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("not-a-disc-\(UUID().uuidString).chd")
        try Data(repeating: 0, count: 200).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(CHDDiscImage.listing(of: url) == nil)
    }
}
