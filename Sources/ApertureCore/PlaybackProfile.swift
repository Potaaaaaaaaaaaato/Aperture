import Foundation

/// Deliberately conservative for the A8. A decoder's ability to accept a codec
/// does not mean that codec is inexpensive to play on Apple TV HD.
public enum PlaybackProfile {
    public static func appleTVHD(maxBitrate: Int = 20_000_000) -> [String: Any] {
        [
            "Name": "Aperture Apple TV HD",
            "MaxStreamingBitrate": maxBitrate,
            "MaxStaticBitrate": maxBitrate,
            "DirectPlayProfiles": [[
                "Type": "Video", "Container": "mp4,m4v,mov,mkv,ts,mpegts",
                "VideoCodec": "h264", "AudioCodec": "aac,ac3,eac3,mp3,alac,flac"
            ]],
            "CodecProfiles": [[
                "Type": "Video", "Codec": "h264",
                "Conditions": [
                    condition("Width", "1920"), condition("Height", "1080"),
                    condition("VideoFramerate", "60"), condition("VideoLevel", "42"),
                    condition("VideoBitDepth", "8"),
                    ["Condition": "EqualsAny", "Property": "VideoProfile", "Value": "baseline|constrained baseline|main|high", "IsRequired": true],
                    ["Condition": "Equals", "Property": "VideoRangeType", "Value": "SDR", "IsRequired": false]
                ]
            ]],
            "TranscodingProfiles": [[
                "Type": "Video", "Context": "Streaming", "Protocol": "hls", "Container": "ts",
                "VideoCodec": "h264", "AudioCodec": "aac,ac3", "MaxAudioChannels": "6",
                "BreakOnNonKeyFrames": true
            ]],
            "SubtitleProfiles": [
                ["Format": "srt", "Method": "External"], ["Format": "ass", "Method": "External"],
                ["Format": "ssa", "Method": "External"], ["Format": "subrip", "Method": "External"],
                ["Format": "vtt", "Method": "External"],
                ["Format": "pgssub", "Method": "Encode"], ["Format": "dvdsub", "Method": "Encode"]
            ]
        ]
    }

    /// Keep conservative SDR codec limits until physical iPhone validation.
    public static func current(maxBitrate: Int = 20_000_000) -> [String: Any] {
        var profile = appleTVHD(maxBitrate: maxBitrate)
        #if os(iOS)
        profile["Name"] = "Aperture iOS — conservative SDR 1080p"
        #endif
        return profile
    }

    private static func condition(_ property: String, _ value: String) -> [String: Any] {
        ["Condition": "LessThanEqual", "Property": property, "Value": value, "IsRequired": true]
    }
}
