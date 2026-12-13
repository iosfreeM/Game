import Foundation
import UIKit

final class WorldMapData {
    static let mapSize = 72
    static let tileSize: CGFloat = 48.0
    static let chunkSize = 8

    let tiles: [[TileType]]
    let npcs: [NPCSpawn]
    let enemies: [EnemySpawn]
    let collectibles: [WorldCollectible]

    init() {
        var grid = Array(
            repeating: Array(repeating: TileType.grass, count: WorldMapData.mapSize),
            count: WorldMapData.mapSize
        )

        // 1. Border walls
        for i in 0..<WorldMapData.mapSize {
            grid[0][i] = .wall
            grid[WorldMapData.mapSize - 1][i] = .wall
            grid[i][0] = .wall
            grid[i][WorldMapData.mapSize - 1] = .wall
        }

        // 2. Base biomes
        for y in 1..<(WorldMapData.mapSize - 1) {
            for x in 1..<(WorldMapData.mapSize - 1) {
                let biome = WorldMapData.biomeAt(x: x, y: y)
                switch biome {
                case .village:
                    grid[y][x] = .grass
                case .woods:
                    grid[y][x] = .grass
                case .ruins:
                    grid[y][x] = ((x + y) % 5 == 0) ? .grass : .ruinFloor
                case .ashen:
                    grid[y][x] = .ash
                case .citadel:
                    grid[y][x] = .citadelFloor
                }
            }
        }

        // 3. Deterministic pseudo-random obstacles per biome
        for y in 2..<(WorldMapData.mapSize - 2) {
            for x in 2..<(WorldMapData.mapSize - 2) {
                let h = WorldMapData.hash(x: x, y: y)
                let biome = WorldMapData.biomeAt(x: x, y: y)
                switch biome {
                case .woods:
                    if h % 7 == 0 { grid[y][x] = .tree }
                    else if h % 23 == 0 { grid[y][x] = .rock }
                case .ruins:
                    if h % 11 == 0 { grid[y][x] = .wall }
                    else if h % 19 == 0 { grid[y][x] = .rock }
                case .ashen:
                    if h % 9 == 0 { grid[y][x] = .rock }
                    else if h % 17 == 0 { grid[y][x] = .lava }
                case .citadel:
                    if h % 16 == 0 { grid[y][x] = .wall }
                case .village:
                    break
                }
            }
        }

        // 4. River separating Village/Woods from Ruins/Ashen
        for x in 1..<(WorldMapData.mapSize - 1) {
            let riverY = 26 + Int(sin(Double(x) * 0.18) * 1.5)
            for dy in 0...1 {
                let ry = riverY + dy
                if ry > 1 && ry < WorldMapData.mapSize - 1 {
                    grid[ry][x] = (x > 35) ? .lava : .water
                }
            }
        }

        // Sand banks near water
        for y in 23...30 {
            for x in 2..<(WorldMapData.mapSize - 2) {
                if grid[y][x] == .grass && (grid[y + 1][x] == .water || grid[y - 1][x] == .water) {
                    grid[y][x] = .sand
                }
            }
        }

        // 5. Village walls & plaza (x: 3..22, y: 3..22)
        for x in 3...22 {
            grid[3][x] = .wall
            grid[22][x] = .wall
        }
        for y in 3...22 {
            grid[y][3] = .wall
            grid[y][22] = .wall
        }
        // Village interior clear + cobble plaza
        for y in 4...21 {
            for x in 4...21 {
                grid[y][x] = .grass
            }
        }
        for y in 8...16 {
            for x in 8...16 {
                grid[y][x] = .cobble
            }
        }
        // Decorative trees in village corners
        for (tx, ty) in [(5, 5), (6, 5), (20, 5), (5, 20), (20, 20), (19, 20)] {
            grid[ty][tx] = .tree
        }

        // 6. Carve guaranteed main roads & bridges
        // East road from Village (16, 12) -> Woods (58, 14)
        WorldMapData.carvePath(&grid, from: (16, 12), to: (58, 12), width: 2, tile: .cobble)
        WorldMapData.carvePath(&grid, from: (58, 12), to: (58, 22), width: 2, tile: .cobble)
        // North road from Village (12, 16) -> Ruins Altar (16, 54)
        WorldMapData.carvePath(&grid, from: (12, 16), to: (12, 32), width: 2, tile: .cobble)
        WorldMapData.carvePath(&grid, from: (12, 32), to: (16, 54), width: 2, tile: .ruinFloor)
        // Bridge across river at x=11..13, y=24..29
        for y in 24...29 {
            for x in 11...13 {
                if grid[y][x] == .water || grid[y][x] == .lava {
                    grid[y][x] = .bridge
                } else {
                    grid[y][x] = .cobble
                }
            }
        }
        // East-North bridge from Woods (44, 12) -> Ashen Wastes (44, 44) -> Citadel (60, 61)
        WorldMapData.carvePath(&grid, from: (44, 12), to: (44, 44), width: 2, tile: .ash)
        for y in 24...29 {
            for x in 43...45 {
                if grid[y][x] == .water || grid[y][x] == .lava {
                    grid[y][x] = .bridge
                }
            }
        }
        // Connect Ruins (16, 54) -> Ashen (44, 44)
        WorldMapData.carvePath(&grid, from: (16, 44), to: (44, 44), width: 2, tile: .cobble)
        // Connect Ashen (44, 44) -> Citadel Arena (60, 60)
        WorldMapData.carvePath(&grid, from: (44, 44), to: (60, 44), width: 2, tile: .ash)
        WorldMapData.carvePath(&grid, from: (60, 44), to: (60, 60), width: 2, tile: .citadelFloor)

        // 7. Clear Citadel Boss Arena (x: 53..67, y: 55..67)
        for y in 55...67 {
            for x in 53...67 {
                grid[y][x] = .citadelFloor
            }
        }
        // Clear Ruins Altar area (x: 13..19, y: 51..57)
        for y in 51...57 {
            for x in 13...19 {
                grid[y][x] = .ruinFloor
            }
        }
        // Clear Shard clearings
        for (cx, cy) in [(58, 14), (8, 42), (28, 60)] {
            for dy in -2...2 {
                for dx in -2...2 {
                    let nx = cx + dx
                    let ny = cy + dy
                    if nx > 1 && ny > 1 && nx < WorldMapData.mapSize - 2 && ny < WorldMapData.mapSize - 2 {
                        if !grid[ny][nx].isWalkable {
                            grid[ny][nx] = (cy < 26) ? .grass : .ruinFloor
                        }
                    }
                }
            }
        }

        self.tiles = grid

        // NPCs
        self.npcs = [
            NPCSpawn(id: "npc_elder", kind: .elder, gridX: 12, gridY: 15),
            NPCSpawn(id: "npc_blacksmith", kind: .blacksmith, gridX: 8, gridY: 12),
            NPCSpawn(id: "npc_alchemist", kind: .alchemist, gridX: 16, gridY: 12),
            NPCSpawn(id: "npc_fountain", kind: .fountain, gridX: 12, gridY: 9),
            NPCSpawn(id: "npc_altar", kind: .altar, gridX: 16, gridY: 54)
        ]

        // Enemies
        self.enemies = [
            // Woods (Slimes & Goblins)
            EnemySpawn(id: "e_slime_1", kind: .slime, gridX: 28, gridY: 10),
            EnemySpawn(id: "e_slime_2", kind: .slime, gridX: 33, gridY: 16),
            EnemySpawn(id: "e_slime_3", kind: .slime, gridX: 40, gridY: 8),
            EnemySpawn(id: "e_gob_1", kind: .goblin, gridX: 35, gridY: 12),
            EnemySpawn(id: "e_gob_2", kind: .goblin, gridX: 46, gridY: 16),
            EnemySpawn(id: "e_gob_3", kind: .goblin, gridX: 52, gridY: 10),
            EnemySpawn(id: "e_gob_4", kind: .goblin, gridX: 58, gridY: 16),
            EnemySpawn(id: "e_gob_5", kind: .goblin, gridX: 62, gridY: 20),
            EnemySpawn(id: "e_gob_6", kind: .goblin, gridX: 48, gridY: 21),

            // Ruins (Skeletons)
            EnemySpawn(id: "e_skel_1", kind: .skeleton, gridX: 10, gridY: 36),
            EnemySpawn(id: "e_skel_2", kind: .skeleton, gridX: 18, gridY: 42),
            EnemySpawn(id: "e_skel_3", kind: .skeleton, gridX: 14, gridY: 49),
            EnemySpawn(id: "e_skel_4", kind: .skeleton, gridX: 24, gridY: 54),
            EnemySpawn(id: "e_skel_5", kind: .skeleton, gridX: 28, gridY: 58),

            // Ashen Wastes (Imps & Skeletons)
            EnemySpawn(id: "e_imp_1", kind: .imp, gridX: 40, gridY: 36),
            EnemySpawn(id: "e_imp_2", kind: .imp, gridX: 48, gridY: 40),
            EnemySpawn(id: "e_imp_3", kind: .imp, gridX: 54, gridY: 36),
            EnemySpawn(id: "e_imp_4", kind: .imp, gridX: 58, gridY: 46),
            EnemySpawn(id: "e_imp_5", kind: .imp, gridX: 46, gridY: 48),
            EnemySpawn(id: "e_skel_6", kind: .skeleton, gridX: 62, gridY: 44),

            // Boss
            EnemySpawn(id: "e_boss_malakor", kind: .boss, gridX: 60, gridY: 62)
        ]

        // Collectibles (3 Shards, 4 Herbs, 5 Chests)
        self.collectibles = [
            // Shards
            WorldCollectible(id: "shard_woods", kind: .shard, gridX: 58, gridY: 14),
            WorldCollectible(id: "shard_ruins_1", kind: .shard, gridX: 8, gridY: 42),
            WorldCollectible(id: "shard_ruins_2", kind: .shard, gridX: 28, gridY: 60),

            // Herbs (for Alchemist)
            WorldCollectible(id: "herb_1", kind: .herb, gridX: 29, gridY: 19),
            WorldCollectible(id: "herb_2", kind: .herb, gridX: 38, gridY: 20),
            WorldCollectible(id: "herb_3", kind: .herb, gridX: 50, gridY: 7),
            WorldCollectible(id: "herb_4", kind: .herb, gridX: 63, gridY: 12),

            // Chests
            WorldCollectible(id: "chest_woods_1", kind: .chest, gridX: 64, gridY: 6),
            WorldCollectible(id: "chest_woods_2", kind: .chest, gridX: 31, gridY: 6),
            WorldCollectible(id: "chest_ruins_1", kind: .chest, gridX: 6, gridY: 62),
            WorldCollectible(id: "chest_ashen_1", kind: .chest, gridX: 65, gridY: 34),
            WorldCollectible(id: "chest_citadel", kind: .chest, gridX: 64, gridY: 65)
        ]
    }

    static func biomeAt(x: Int, y: Int) -> BiomeType {
        if x <= 24 && y <= 24 { return .village }
        if x >= 50 && y >= 53 { return .citadel }
        if y <= 26 && x > 24 { return .woods }
        if x <= 34 && y > 24 { return .ruins }
        return .ashen
    }

    static func chunkKey(x: Int, y: Int) -> String {
        "\(x / chunkSize)_\(y / chunkSize)"
    }

    func tileAt(x: Int, y: Int) -> TileType {
        guard x >= 0, x < WorldMapData.mapSize, y >= 0, y < WorldMapData.mapSize else {
            return .wall
        }
        return tiles[y][x]
    }

    func isWalkable(worldPoint: CGPoint) -> Bool {
        let gx = Int(floor(worldPoint.x / WorldMapData.tileSize))
        let gy = Int(floor(worldPoint.y / WorldMapData.tileSize))
        return tileAt(x: gx, y: gy).isWalkable
    }

    func gridCoord(for worldPoint: CGPoint) -> (Int, Int) {
        (Int(floor(worldPoint.x / WorldMapData.tileSize)), Int(floor(worldPoint.y / WorldMapData.tileSize)))
    }

    func worldCenter(gridX: Int, gridY: Int) -> CGPoint {
        CGPoint(
            x: (CGFloat(gridX) + 0.5) * WorldMapData.tileSize,
            y: (CGFloat(gridY) + 0.5) * WorldMapData.tileSize
        )
    }

    private static func hash(x: Int, y: Int) -> Int {
        var h = x &* 374761393 &+ y &* 668265263
        h = (h ^ (h >> 13)) &* 1274126177
        return abs(h ^ (h >> 16))
    }

    private static func carvePath(
        _ grid: inout [[TileType]],
        from: (Int, Int),
        to: (Int, Int),
        width: Int,
        tile: TileType
    ) {
        var cx = from.0
        var cy = from.1
        while cx != to.0 || cy != to.1 {
            for dy in -(width / 2)...(width / 2) {
                for dx in -(width / 2)...(width / 2) {
                    let nx = max(1, min(mapSize - 2, cx + dx))
                    let ny = max(1, min(mapSize - 2, cy + dy))
                    if grid[ny][nx] != .water && grid[ny][nx] != .lava {
                        grid[ny][nx] = tile
                    }
                }
            }
            if cx < to.0 { cx += 1 }
            else if cx > to.0 { cx -= 1 }
            else if cy < to.1 { cy += 1 }
            else if cy > to.1 { cy -= 1 }
        }
    }

    func renderMinimapImage(discoveredChunks: Set<String>, revealAll: Bool = false) -> UIImage {
        let size = WorldMapData.mapSize
        let scale = 3
        let imgSize = CGSize(width: size * scale, height: size * scale)
        let renderer = UIGraphicsImageRenderer(size: imgSize)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1).setFill()
            cg.fill(CGRect(origin: .zero, size: imgSize))

            for y in 0..<size {
                for x in 0..<size {
                    let key = WorldMapData.chunkKey(x: x, y: y)
                    let isDiscovered = revealAll || discoveredChunks.contains(key)
                    if isDiscovered {
                        tiles[y][x].minimapColor.setFill()
                    } else {
                        UIColor(red: 0.08, green: 0.09, blue: 0.14, alpha: 1).setFill()
                    }
                    // Flip Y so north is at top of UIImage
                    let drawY = (size - 1 - y) * scale
                    cg.fill(CGRect(x: x * scale, y: drawY, width: scale, height: scale))
                }
            }
        }
    }
}
