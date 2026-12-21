#!/usr/bin/env swift
// Derive iPhone/iPad icon assets from Aperture's existing tvOS artwork.
// No third-party packages, network access, or image synthesis.
import AppKit
import CryptoKit
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let manager = FileManager.default
let sourceBase = "Aperture-Icons.xcassets/Aperture.brandassets/App Icon - App Store.imagestack"
let frontPath = sourceBase + "/Front.imagestacklayer/Content.imageset/Front-1280x768.png"
let backPath = sourceBase + "/Back.imagestacklayer/Content.imageset/Back-1280x768.png"
let assetPath = "Aperture-Icons.xcassets/Aperture-iOS.appiconset"
let packPath = "Artwork/iOS"
let assets = root.appendingPathComponent(assetPath)
let pack = root.appendingPathComponent(packPath)

func readImage(_ path: String) throws -> CGImage {
    let url = root.appendingPathComponent(path)
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        throw NSError(domain: "ApertureIcons", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cannot read " + path])
    }
    return image
}

func writePNG(_ image: CGImage, to url: URL) throws {
    try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "ApertureIcons", code: 2)
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw NSError(domain: "ApertureIcons", code: 3) }
    // Validate the actual encoded file, not just its input dimensions.
    let encoded = CGImageSourceCreateWithURL(url as CFURL, nil)!
    let decoded = CGImageSourceCreateImageAtIndex(encoded, 0, nil)!
    precondition(decoded.width == image.width && decoded.height == image.height)
}

func json(_ value: Any, to url: URL) throws {
    let data = try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys])
    try (data + Data([10])).write(to: url)
}

let front = try readImage(frontPath)
let back = try readImage(backPath)
precondition(front.width == 1280 && front.height == 768, "Review symbol extraction for a new tvOS layout.")
let pixels = NSBitmapImageRep(cgImage: front)
// The upper part contains the mark; the tvOS wordmark below is deliberately omitted on iOS.
var minX = front.width, minY = front.height, maxX = -1, maxY = -1
for y in 0..<Int(Double(front.height) * 0.65) {
    for x in 0..<front.width {
        guard let color = pixels.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) else { continue }
        if color.alphaComponent > 0.5 && color.redComponent > 0.5 {
            minX = min(minX, x); maxX = max(maxX, x)
            minY = min(minY, y); maxY = max(maxY, y)
        }
    }
}
precondition(maxX > minX && abs((maxX - minX) - (maxY - minY)) <= 2, "Expected the circular Aperture mark.")
let rect = CGRect(x: minX - 2, y: minY - 2, width: maxX - minX + 5, height: maxY - minY + 5)
let symbol = front.cropping(to: rect)!
let backdrop = NSBitmapImageRep(cgImage: back).colorAt(x: 0, y: 0)!.usingColorSpace(.sRGB)!
let space = CGColorSpace(name: CGColorSpace.sRGB)!

enum Appearance: String, CaseIterable {
    case standard, dark, tinted
    var folder: String { switch self { case .standard: return "Standard"; case .dark: return "Sombre"; case .tinted: return "Teintee" } }
}

func render(size: Int, appearance: Appearance) -> CGImage {
    let transparent = appearance == .dark
    let alpha = transparent ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast
    let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                            bytesPerRow: size * 4, space: space,
                            bitmapInfo: alpha.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
    if !transparent {
        let color = appearance == .tinted
            ? CGColor(gray: 0, alpha: 1)
            : CGColor(colorSpace: space, components: [backdrop.redComponent, backdrop.greenComponent, backdrop.blueComponent, 1])!
        context.setFillColor(color)
        context.fill(CGRect(x: 0, y: 0, width: size, height: size))
    }
    context.interpolationQuality = .high
    context.setShouldAntialias(true)
    let side = CGFloat(size) * 680 / 1024
    context.draw(symbol, in: CGRect(x: (CGFloat(size) - side) / 2, y: (CGFloat(size) - side) / 2,
                                   width: side, height: side))
    return context.makeImage()!
}

try manager.createDirectory(at: assets, withIntermediateDirectories: true)
try manager.createDirectory(at: pack, withIntermediateDirectories: true)
var entries: [[String: Any]] = []
for appearance in Appearance.allCases {
    let filename = "AppIcon-" + appearance.rawValue + "-1024.png"
    try writePNG(render(size: 1024, appearance: appearance), to: assets.appendingPathComponent(filename))
    var entry: [String: Any] = ["filename": filename, "idiom": "universal", "platform": "ios", "size": "1024x1024"]
    if appearance != .standard {
        entry["appearances"] = [["appearance": "luminosity", "value": appearance.rawValue]]
    }
    entries.append(entry)
}
try json(["images": entries, "info": ["author": "xcode", "version": 1]],
         to: assets.appendingPathComponent("Contents.json"))

// Explicit exports for every current iPhone/iPad icon context, in addition to
// Xcode's single-size catalog, which generates the target's required renditions.
let formats: [(String, Double, Int)] = [
    ("iPhone-Notifications", 20, 2), ("iPhone-Notifications", 20, 3),
    ("iPhone-Reglages", 29, 2), ("iPhone-Reglages", 29, 3),
    ("iPhone-Recherche", 40, 2), ("iPhone-Recherche", 40, 3),
    ("iPhone-Accueil", 60, 2), ("iPhone-Accueil", 60, 3),
    ("iPad-Notifications", 20, 1), ("iPad-Notifications", 20, 2),
    ("iPad-Reglages", 29, 1), ("iPad-Reglages", 29, 2),
    ("iPad-Recherche", 40, 1), ("iPad-Recherche", 40, 2),
    ("iPad-Accueil", 76, 1), ("iPad-Accueil", 76, 2),
    ("iPad-Pro-Accueil", 83.5, 2), ("App-Store", 1024, 1)
]
var exports: [[String: Any]] = []
for appearance in Appearance.allCases {
    var rendered: [Int: CGImage] = [:]
    for (usage, points, scale) in formats {
        let size = Int(points * Double(scale))
        let filename = usage + "-" + String(size) + "px@" + String(scale) + "x.png"
        let path = "Exports/" + appearance.folder + "/" + filename
        if rendered[size] == nil { rendered[size] = render(size: size, appearance: appearance) }
        try writePNG(rendered[size]!, to: pack.appendingPathComponent(path))
        exports.append(["file": path, "appearance": appearance.rawValue, "points": points, "scale": scale,
                        "pixels": size, "alpha": appearance == .dark])
    }
}
let sources: [[String: Any]] = try [frontPath, backPath].map { path in
    ["file": path, "sha256": SHA256.hash(data: try Data(contentsOf: root.appendingPathComponent(path))).description]
}
try json(["sources": sources, "symbolCrop": ["x": rect.minX, "y": rect.minY, "width": rect.width, "height": rect.height],
          "markWidthAt1024": 680, "exports": exports], to: pack.appendingPathComponent("Manifest.json"))
try """
# Icônes Aperture pour iOS et iPadOS

Symbole monochrome extrait du calque tvOS existant, centré sans déformation.
Le nom écrit sous le symbole sur Apple TV est omis pour rester lisible aux petites tailles.
Le fond standard reprend la couleur du calque arrière tvOS. Aucun coin arrondi
n’est dessiné : iOS applique son propre masque.

- Standard : symbole blanc sur fond sombre opaque, identité tvOS.
- Sombre : symbole blanc sur fond transparent, pour le fond système.
- Teintée : image en niveaux de gris destinée à la teinte choisie dans iOS.
- Trois masters 1024 × 1024 dans Aperture-iOS.appiconset.
- Exports nommés pour iPhone/iPad : accueil, notifications, Réglages, recherche
  et App Store (20 à 1024 pixels ; échelles 1×/2×/3× selon l’usage).
- Les apparences système supplémentaires sont dérivées par iOS ; ce pack
  utilise un catalogue PNG, pas un document multicouche Icon Composer.

Le catalogue intégré est Aperture-Icons.xcassets/Aperture-iOS.appiconset.
Xcode génère les déclinaisons nécessaires depuis ses masters 1024 pixels.
Seule la cible Aperture-iOS utilise cet ensemble ; tvOS conserve Aperture.

Régénération depuis la racine du dépôt :
    swift Scripts/generate_ios_icons.swift
    python3 Scripts/generate_project.py
    python3 Scripts/package_ios_icons.py

Manifest.json donne les sources relatives, leurs empreintes et chaque format.
Ces images dérivent de l’identité d’Aperture et conservent sa licence
GPL-3.0-only ; voir LICENSE à la racine du dépôt.
""".write(to: pack.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)
print("Generated 3 iOS icon masters and " + String(exports.count) + " explicit exports from the tvOS layers.")
