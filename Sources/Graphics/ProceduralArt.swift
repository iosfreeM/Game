import Foundation
import SpriteKit
import UIKit

final class ProceduralArt {
    static let shared = ProceduralArt()

    private var tileCache: [TileType: SKTexture] = [:]
    private var enemyCache: [EnemyKind: SKTexture] = [:]
    private var npcCache: [NPCKind: SKTexture] = [:]
    private var collectibleCache: [CollectibleKind: SKTexture] = [:]
    private(set) lazy var heroTexture: SKTexture = makeHeroTexture()
    private(set) lazy var shadowTexture: SKTexture = makeShadowTexture()
    private(set) lazy var slashTexture: SKTexture = makeSlashTexture()

    private init() {}

    func tileTexture(for type: TileType) -> SKTexture {
        if let cached = tileCache[type] { return cached }
        let tex = makeTileTexture(type)
        tileCache[type] = tex
        return tex
    }

    func enemyTexture(for kind: EnemyKind) -> SKTexture {
        if let cached = enemyCache[kind] { return cached }
        let tex = makeEnemyTexture(kind)
        enemyCache[kind] = tex
        return tex
    }

    func npcTexture(for kind: NPCKind) -> SKTexture {
        if let cached = npcCache[kind] { return cached }
        let tex = makeNPCTexture(kind)
        npcCache[kind] = tex
        return tex
    }

    func collectibleTexture(for kind: CollectibleKind) -> SKTexture {
        if let cached = collectibleCache[kind] { return cached }
        let tex = makeCollectibleTexture(kind)
        collectibleCache[kind] = tex
        return tex
    }

    private func render(size: CGSize, _ draw: (CGContext) -> Void) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            draw(ctx.cgContext)
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }

    private func makeTileTexture(_ type: TileType) -> SKTexture {
        let s: CGFloat = 48
        return render(size: CGSize(width: s, height: s)) { cg in
            switch type {
            case .grass:
                UIColor(red: 0.16, green: 0.42, blue: 0.22, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.21, green: 0.50, blue: 0.27, alpha: 0.7).setFill()
                cg.fillEllipse(in: CGRect(x: 6, y: 8, width: 10, height: 6))
                cg.fillEllipse(in: CGRect(x: 28, y: 30, width: 12, height: 7))
                UIColor(red: 0.28, green: 0.58, blue: 0.32, alpha: 0.85).setFill()
                cg.fill(CGRect(x: 14, y: 24, width: 2, height: 5))
                cg.fill(CGRect(x: 34, y: 12, width: 2, height: 5))

            case .cobble:
                UIColor(red: 0.36, green: 0.34, blue: 0.31, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                let stones = [
                    CGRect(x: 2, y: 2, width: 20, height: 14),
                    CGRect(x: 25, y: 2, width: 21, height: 14),
                    CGRect(x: 4, y: 19, width: 16, height: 12),
                    CGRect(x: 23, y: 19, width: 22, height: 12),
                    CGRect(x: 2, y: 34, width: 22, height: 12),
                    CGRect(x: 27, y: 34, width: 19, height: 12)
                ]
                for (idx, r) in stones.enumerated() {
                    let shade: CGFloat = idx % 2 == 0 ? 0.50 : 0.44
                    UIColor(red: shade, green: shade - 0.02, blue: shade - 0.05, alpha: 1).setFill()
                    UIBezierPath(roundedRect: r, cornerRadius: 3).fill()
                }

            case .water:
                UIColor(red: 0.09, green: 0.32, blue: 0.56, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.24, green: 0.62, blue: 0.85, alpha: 0.45).setStroke()
                cg.setLineWidth(2)
                cg.move(to: CGPoint(x: 6, y: 14))
                cg.addQuadCurve(to: CGPoint(x: 26, y: 14), control: CGPoint(x: 16, y: 10))
                cg.move(to: CGPoint(x: 20, y: 34))
                cg.addQuadCurve(to: CGPoint(x: 42, y: 34), control: CGPoint(x: 31, y: 30))
                cg.strokePath()

            case .bridge:
                UIColor(red: 0.34, green: 0.22, blue: 0.12, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                for i in 0..<4 {
                    let y = CGFloat(i) * 12 + 1
                    UIColor(red: 0.54, green: 0.36, blue: 0.20, alpha: 1).setFill()
                    cg.fill(CGRect(x: 2, y: y, width: s - 4, height: 9))
                }
                UIColor(red: 0.24, green: 0.15, blue: 0.08, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: 4, height: s))
                cg.fill(CGRect(x: s - 4, y: 0, width: 4, height: s))

            case .ruinFloor:
                UIColor(red: 0.22, green: 0.27, blue: 0.33, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.30, green: 0.36, blue: 0.43, alpha: 1).setFill()
                cg.fill(CGRect(x: 2, y: 2, width: 20, height: 20))
                cg.fill(CGRect(x: 25, y: 25, width: 21, height: 21))
                UIColor(red: 0.26, green: 0.32, blue: 0.39, alpha: 1).setFill()
                cg.fill(CGRect(x: 25, y: 2, width: 21, height: 20))
                cg.fill(CGRect(x: 2, y: 25, width: 20, height: 21))

            case .ash:
                UIColor(red: 0.18, green: 0.15, blue: 0.17, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.25, green: 0.21, blue: 0.22, alpha: 0.8).setFill()
                cg.fillEllipse(in: CGRect(x: 8, y: 10, width: 12, height: 8))
                cg.fillEllipse(in: CGRect(x: 28, y: 28, width: 10, height: 8))
                UIColor(red: 0.95, green: 0.42, blue: 0.15, alpha: 0.35).setFill()
                cg.fillEllipse(in: CGRect(x: 34, y: 10, width: 4, height: 4))

            case .lava:
                UIColor(red: 0.72, green: 0.16, blue: 0.05, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.98, green: 0.56, blue: 0.12, alpha: 0.9).setFill()
                cg.fillEllipse(in: CGRect(x: 6, y: 8, width: 18, height: 12))
                cg.fillEllipse(in: CGRect(x: 24, y: 26, width: 16, height: 12))
                UIColor(red: 1.0, green: 0.86, blue: 0.35, alpha: 0.85).setFill()
                cg.fillEllipse(in: CGRect(x: 11, y: 11, width: 7, height: 5))

            case .citadelFloor:
                UIColor(red: 0.14, green: 0.11, blue: 0.20, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.20, green: 0.16, blue: 0.29, alpha: 1).setStroke()
                cg.setLineWidth(1.5)
                cg.stroke(CGRect(x: 2, y: 2, width: s - 4, height: s - 4))
                UIColor(red: 0.55, green: 0.28, blue: 0.85, alpha: 0.22).setFill()
                cg.fillEllipse(in: CGRect(x: 20, y: 20, width: 8, height: 8))

            case .wall:
                UIColor(red: 0.16, green: 0.17, blue: 0.22, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.28, green: 0.30, blue: 0.36, alpha: 1).setFill()
                cg.fill(CGRect(x: 2, y: 4, width: s - 4, height: 18))
                cg.fill(CGRect(x: 2, y: 26, width: 20, height: 18))
                cg.fill(CGRect(x: 26, y: 26, width: 20, height: 18))
                UIColor(red: 0.38, green: 0.40, blue: 0.46, alpha: 1).setFill()
                cg.fill(CGRect(x: 2, y: 4, width: s - 4, height: 4))

            case .tree:
                UIColor(red: 0.16, green: 0.42, blue: 0.22, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                // Shadow
                UIColor(red: 0.05, green: 0.12, blue: 0.06, alpha: 0.45).setFill()
                cg.fillEllipse(in: CGRect(x: 8, y: 30, width: 32, height: 14))
                // Trunk
                UIColor(red: 0.38, green: 0.24, blue: 0.13, alpha: 1).setFill()
                cg.fill(CGRect(x: 20, y: 26, width: 8, height: 14))
                // Canopy
                UIColor(red: 0.09, green: 0.29, blue: 0.14, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 6, y: 4, width: 36, height: 30))
                UIColor(red: 0.15, green: 0.44, blue: 0.21, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 10, y: 6, width: 26, height: 22))

            case .rock:
                UIColor(red: 0.24, green: 0.24, blue: 0.26, alpha: 0.25).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.28, green: 0.29, blue: 0.33, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 7, y: 12, width: 34, height: 26), cornerRadius: 10).fill()
                UIColor(red: 0.45, green: 0.47, blue: 0.52, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 10, y: 13, width: 24, height: 15), cornerRadius: 7).fill()

            case .sand:
                UIColor(red: 0.72, green: 0.64, blue: 0.44, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: s, height: s))
                UIColor(red: 0.80, green: 0.72, blue: 0.52, alpha: 0.7).setFill()
                cg.fillEllipse(in: CGRect(x: 10, y: 16, width: 10, height: 5))
                cg.fillEllipse(in: CGRect(x: 28, y: 32, width: 12, height: 5))
            }
        }
    }

    private func makeHeroTexture() -> SKTexture {
        let s: CGFloat = 56
        return render(size: CGSize(width: s, height: s)) { cg in
            // Cloak / body
            UIColor(red: 0.12, green: 0.24, blue: 0.52, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(x: 14, y: 18, width: 28, height: 28), cornerRadius: 10).fill()

            // Golden armor trim
            UIColor(red: 0.96, green: 0.76, blue: 0.24, alpha: 1).setStroke()
            cg.setLineWidth(2.5)
            cg.stroke(CGRect(x: 16, y: 20, width: 24, height: 22))

            // Head / Hood
            UIColor(red: 0.16, green: 0.32, blue: 0.66, alpha: 1).setFill()
            cg.fillEllipse(in: CGRect(x: 16, y: 6, width: 24, height: 22))

            // Face shadow + glowing Aether eyes
            UIColor(red: 0.07, green: 0.10, blue: 0.18, alpha: 1).setFill()
            cg.fillEllipse(in: CGRect(x: 20, y: 12, width: 16, height: 11))
            UIColor(red: 0.35, green: 0.88, blue: 1.0, alpha: 1).setFill()
            cg.fill(CGRect(x: 23, y: 16, width: 3.5, height: 3.5))
            cg.fill(CGRect(x: 29.5, y: 16, width: 3.5, height: 3.5))

            // Sword on right hand
            UIColor(red: 0.86, green: 0.94, blue: 1.0, alpha: 1).setFill()
            cg.fill(CGRect(x: 42, y: 8, width: 5, height: 24))
            UIColor(red: 0.96, green: 0.72, blue: 0.18, alpha: 1).setFill()
            cg.fill(CGRect(x: 39, y: 30, width: 11, height: 4))
        }
    }

    private func makeEnemyTexture(_ kind: EnemyKind) -> SKTexture {
        let size: CGFloat = (kind == .boss) ? 88 : 52
        return render(size: CGSize(width: size, height: size)) { cg in
            switch kind {
            case .slime:
                UIColor(red: 0.45, green: 0.18, blue: 0.72, alpha: 0.92).setFill()
                cg.fillEllipse(in: CGRect(x: 8, y: 16, width: 36, height: 28))
                UIColor(red: 0.70, green: 0.42, blue: 0.96, alpha: 0.6).setFill()
                cg.fillEllipse(in: CGRect(x: 14, y: 20, width: 14, height: 10))
                UIColor(red: 1.0, green: 0.35, blue: 0.45, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 17, y: 27, width: 5, height: 5))
                cg.fillEllipse(in: CGRect(x: 30, y: 27, width: 5, height: 5))

            case .goblin:
                // Body
                UIColor(red: 0.30, green: 0.56, blue: 0.22, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 14, y: 20, width: 24, height: 22), cornerRadius: 8).fill()
                // Ears
                cg.fillEllipse(in: CGRect(x: 6, y: 12, width: 12, height: 6))
                cg.fillEllipse(in: CGRect(x: 34, y: 12, width: 12, height: 6))
                // Head
                cg.fillEllipse(in: CGRect(x: 15, y: 7, width: 22, height: 18))
                // Eyes
                UIColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 1).setFill()
                cg.fill(CGRect(x: 20, y: 14, width: 4, height: 3))
                cg.fill(CGRect(x: 28, y: 14, width: 4, height: 3))
                // Dagger
                UIColor(red: 0.78, green: 0.82, blue: 0.88, alpha: 1).setFill()
                cg.fill(CGRect(x: 39, y: 18, width: 4, height: 14))

            case .skeleton:
                // Dark armor
                UIColor(red: 0.24, green: 0.28, blue: 0.35, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 13, y: 20, width: 26, height: 24), cornerRadius: 6).fill()
                // Skull
                UIColor(red: 0.88, green: 0.90, blue: 0.92, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 16, y: 6, width: 20, height: 18))
                // Glowing cyan eyes
                UIColor(red: 0.22, green: 0.86, blue: 1.0, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 20, y: 13, width: 4, height: 4))
                cg.fillEllipse(in: CGRect(x: 28, y: 13, width: 4, height: 4))
                // Shield
                UIColor(red: 0.45, green: 0.52, blue: 0.62, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 6, y: 20, width: 9, height: 18), cornerRadius: 3).fill()

            case .imp:
                // Wings
                UIColor(red: 0.58, green: 0.12, blue: 0.14, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 4, y: 14, width: 14, height: 18))
                cg.fillEllipse(in: CGRect(x: 34, y: 14, width: 14, height: 18))
                // Body
                UIColor(red: 0.92, green: 0.30, blue: 0.12, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 14, y: 12, width: 24, height: 28))
                // Horns
                UIColor(red: 0.25, green: 0.10, blue: 0.10, alpha: 1).setFill()
                cg.fill(CGRect(x: 17, y: 4, width: 4, height: 10))
                cg.fill(CGRect(x: 31, y: 4, width: 4, height: 10))
                // Eyes
                UIColor(red: 1.0, green: 0.94, blue: 0.35, alpha: 1).setFill()
                cg.fill(CGRect(x: 20, y: 18, width: 4, height: 3))
                cg.fill(CGRect(x: 28, y: 18, width: 4, height: 3))

            case .boss:
                // Massive armored body
                UIColor(red: 0.18, green: 0.10, blue: 0.24, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 18, y: 26, width: 52, height: 50), cornerRadius: 14).fill()
                // Molten chest core
                UIColor(red: 1.0, green: 0.42, blue: 0.12, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 34, y: 38, width: 20, height: 20))
                // Horned Helm
                UIColor(red: 0.28, green: 0.18, blue: 0.34, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 26, y: 10, width: 36, height: 28))
                UIColor(red: 0.98, green: 0.65, blue: 0.18, alpha: 1).setFill()
                cg.fill(CGRect(x: 20, y: 4, width: 7, height: 16))
                cg.fill(CGRect(x: 61, y: 4, width: 7, height: 16))
                // Glowing eyes
                UIColor(red: 1.0, green: 0.22, blue: 0.18, alpha: 1).setFill()
                cg.fill(CGRect(x: 34, y: 21, width: 6, height: 4))
                cg.fill(CGRect(x: 48, y: 21, width: 6, height: 4))
                // Greatsword
                UIColor(red: 0.95, green: 0.38, blue: 0.14, alpha: 1).setFill()
                cg.fill(CGRect(x: 74, y: 12, width: 8, height: 52))
            }
        }
    }

    private func makeNPCTexture(_ kind: NPCKind) -> SKTexture {
        let s: CGFloat = 54
        return render(size: CGSize(width: s, height: s)) { cg in
            switch kind {
            case .elder:
                UIColor(red: 0.48, green: 0.32, blue: 0.68, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 13, y: 18, width: 28, height: 28), cornerRadius: 10).fill()
                UIColor(red: 0.95, green: 0.84, blue: 0.72, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 17, y: 6, width: 20, height: 18))
                // White beard
                UIColor.white.setFill()
                cg.fillEllipse(in: CGRect(x: 19, y: 16, width: 16, height: 12))

            case .blacksmith:
                UIColor(red: 0.56, green: 0.24, blue: 0.16, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 12, y: 18, width: 30, height: 28), cornerRadius: 8).fill()
                UIColor(red: 0.90, green: 0.74, blue: 0.60, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 17, y: 6, width: 20, height: 18))
                UIColor(red: 0.72, green: 0.76, blue: 0.82, alpha: 1).setFill()
                cg.fill(CGRect(x: 41, y: 18, width: 7, height: 18))

            case .alchemist:
                UIColor(red: 0.16, green: 0.54, blue: 0.48, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 13, y: 18, width: 28, height: 28), cornerRadius: 10).fill()
                UIColor(red: 0.95, green: 0.82, blue: 0.72, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 17, y: 6, width: 20, height: 18))
                UIColor(red: 0.35, green: 0.95, blue: 0.65, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 38, y: 24, width: 9, height: 12))

            case .fountain:
                UIColor(red: 0.56, green: 0.62, blue: 0.68, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 4, y: 6, width: 46, height: 42))
                UIColor(red: 0.24, green: 0.78, blue: 0.96, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 10, y: 12, width: 34, height: 30))
                UIColor(red: 0.80, green: 0.96, blue: 1.0, alpha: 0.85).setFill()
                cg.fillEllipse(in: CGRect(x: 21, y: 21, width: 12, height: 12))

            case .altar:
                UIColor(red: 0.34, green: 0.40, blue: 0.50, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 6, y: 12, width: 42, height: 34), cornerRadius: 8).fill()
                UIColor(red: 0.30, green: 0.82, blue: 1.0, alpha: 0.95).setFill()
                cg.fillEllipse(in: CGRect(x: 17, y: 18, width: 20, height: 20))
            }
        }
    }

    private func makeCollectibleTexture(_ kind: CollectibleKind) -> SKTexture {
        let s: CGFloat = 40
        return render(size: CGSize(width: s, height: s)) { cg in
            switch kind {
            case .chest:
                UIColor(red: 0.52, green: 0.30, blue: 0.14, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 5, y: 10, width: 30, height: 22), cornerRadius: 5).fill()
                UIColor(red: 0.96, green: 0.76, blue: 0.22, alpha: 1).setFill()
                cg.fill(CGRect(x: 5, y: 18, width: 30, height: 4))
                cg.fill(CGRect(x: 17, y: 16, width: 6, height: 8))

            case .shard:
                UIColor(red: 0.22, green: 0.80, blue: 1.0, alpha: 1).setFill()
                let path = UIBezierPath()
                path.move(to: CGPoint(x: 20, y: 4))
                path.addLine(to: CGPoint(x: 32, y: 20))
                path.addLine(to: CGPoint(x: 20, y: 36))
                path.addLine(to: CGPoint(x: 8, y: 20))
                path.close()
                path.fill()
                UIColor(red: 0.82, green: 0.96, blue: 1.0, alpha: 0.85).setFill()
                cg.fillEllipse(in: CGRect(x: 16, y: 14, width: 8, height: 12))

            case .herb:
                UIColor(red: 0.22, green: 0.74, blue: 0.38, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 8, y: 18, width: 12, height: 14))
                cg.fillEllipse(in: CGRect(x: 20, y: 18, width: 12, height: 14))
                UIColor(red: 0.50, green: 0.96, blue: 0.82, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 14, y: 8, width: 12, height: 12))
            }
        }
    }

    private func makeShadowTexture() -> SKTexture {
        render(size: CGSize(width: 40, height: 16)) { cg in
            UIColor(red: 0, green: 0, blue: 0, alpha: 0.38).setFill()
            cg.fillEllipse(in: CGRect(x: 2, y: 2, width: 36, height: 12))
        }
    }

    private func makeSlashTexture() -> SKTexture {
        render(size: CGSize(width: 72, height: 72)) { cg in
            UIColor(red: 0.55, green: 0.92, blue: 1.0, alpha: 0.92).setStroke()
            cg.setLineWidth(7)
            cg.setLineCap(.round)
            cg.addArc(center: CGPoint(x: 36, y: 36), radius: 26, startAngle: -0.9, endAngle: 0.9, clockwise: false)
            cg.strokePath()
        }
    }
}
