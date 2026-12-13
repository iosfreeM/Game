import Foundation
import SpriteKit
import UIKit

private final class EnemyNode: SKNode {
    let spawn: EnemySpawn
    let sprite: SKSpriteNode
    let hpBg: SKShapeNode
    let hpFill: SKShapeNode
    var currentHP: Int
    var attackCooldown: TimeInterval = 0
    var specialCooldown: TimeInterval = 3.0
    var hitFlashTimer: TimeInterval = 0
    var knockbackVel: CGVector = .zero
    var isDead: Bool = false
    var respawnTimer: TimeInterval = 0

    init(spawn: EnemySpawn) {
        self.spawn = spawn
        self.currentHP = spawn.kind.maxHP
        self.sprite = SKSpriteNode(texture: ProceduralArt.shared.enemyTexture(for: spawn.kind))
        let barW: CGFloat = (spawn.kind == .boss) ? 72 : 40
        let barH: CGFloat = (spawn.kind == .boss) ? 7 : 5
        self.hpBg = SKShapeNode(rectOf: CGSize(width: barW, height: barH), cornerRadius: 2)
        self.hpFill = SKShapeNode(rectOf: CGSize(width: barW - 2, height: barH - 2), cornerRadius: 1.5)
        super.init()

        let shadow = SKSpriteNode(texture: ProceduralArt.shared.shadowTexture)
        shadow.position = CGPoint(x: 0, y: (spawn.kind == .boss) ? -34 : -20)
        shadow.setScale(spawn.kind == .boss ? 1.8 : 0.95)
        addChild(shadow)

        sprite.zPosition = 2
        addChild(sprite)

        let barY: CGFloat = (spawn.kind == .boss) ? 50 : 30
        hpBg.fillColor = UIColor(white: 0.08, alpha: 0.85)
        hpBg.strokeColor = UIColor(white: 0.35, alpha: 0.7)
        hpBg.lineWidth = 1
        hpBg.position = CGPoint(x: 0, y: barY)
        hpBg.zPosition = 4
        addChild(hpBg)

        hpFill.fillColor = (spawn.kind == .boss) ? .systemOrange : .systemRed
        hpFill.strokeColor = .clear
        hpFill.position = CGPoint(x: 0, y: barY)
        hpFill.zPosition = 5
        addChild(hpFill)

        updateHPBar()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func updateHPBar() {
        let ratio = max(0, CGFloat(currentHP) / CGFloat(spawn.kind.maxHP))
        hpFill.xScale = max(0.001, ratio)
        let barW: CGFloat = (spawn.kind == .boss) ? 70 : 38
        hpFill.position.x = -barW * (1.0 - ratio) * 0.5
        hpBg.isHidden = (currentHP >= spawn.kind.maxHP && spawn.kind != .boss)
        hpFill.isHidden = hpBg.isHidden
    }
}

private final class ProjectileNode: SKNode {
    var velocity: CGVector
    var damage: Int
    var life: TimeInterval = 2.6

    init(velocity: CGVector, damage: Int) {
        self.velocity = velocity
        self.damage = damage
        super.init()
        let orb = SKShapeNode(circleOfRadius: 9)
        orb.fillColor = UIColor(red: 1.0, green: 0.45, blue: 0.12, alpha: 1)
        orb.strokeColor = UIColor(red: 1.0, green: 0.88, blue: 0.4, alpha: 1)
        orb.lineWidth = 2.5
        orb.glowWidth = 6
        addChild(orb)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class GameScene: SKScene {
    unowned let viewModel: GameViewModel

    private let worldNode = SKNode()
    private let mapLayer = SKNode()
    private let entityLayer = SKNode()
    private let vfxLayer = SKNode()
    private let cam = SKCameraNode()

    private var chunkNodes: [String: SKNode] = [:]
    private var playerNode = SKNode()
    private var playerSprite = SKSpriteNode(texture: ProceduralArt.shared.heroTexture)
    private var facingAngle: CGFloat = 0

    private var enemyNodes: [EnemyNode] = []
    private var npcNodes: [(NPCSpawn, SKNode)] = []
    private var collectibleNodes: [String: (WorldCollectible, SKNode)] = [:]
    private var projectiles: [ProjectileNode] = []

    private var lastUpdateTime: TimeInterval = 0
    private var attackCooldown: TimeInterval = 0
    private var comboStep: Int = 0
    private var comboResetTimer: TimeInterval = 0

    private var dashCooldown: TimeInterval = 0
    private let dashMaxCooldown: TimeInterval = 1.4
    private var dashActiveTimer: TimeInterval = 0
    private var dashDirection: CGVector = CGVector(dx: 1, dy: 0)
    private var afterimageTimer: TimeInterval = 0

    private var novaCooldown: TimeInterval = 0
    private let novaMaxCooldown: TimeInterval = 3.5
    private var manaRegenAccumulator: Double = 0
    private var autoSaveTimer: TimeInterval = 0
    private var ambientParticleTimer: TimeInterval = 0
    private var cameraShakeAmount: CGFloat = 0

    private var nearbyInteractableID: String?
    private var nearbyInteractableKind: String? // "npc" or "collectible"

    init(viewModel: GameViewModel, size: CGSize) {
        self.viewModel = viewModel
        super.init(size: size)
        self.scaleMode = .resizeFill
        self.backgroundColor = UIColor(red: 0.05, green: 0.07, blue: 0.11, alpha: 1)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        viewModel.scene = self
        if worldNode.parent == nil {
            addChild(worldNode)
            worldNode.addChild(mapLayer)
            worldNode.addChild(entityLayer)
            worldNode.addChild(vfxLayer)
            addChild(cam)
            camera = cam

            buildTileChunks()
            setupPlayer()
            setupNPCs()
            resetToSaveData()
        }
    }

    private func buildTileChunks() {
        let mapSize = WorldMapData.mapSize
        let chunkSize = WorldMapData.chunkSize
        let tileSize = WorldMapData.tileSize
        let art = ProceduralArt.shared

        for cy in 0..<(mapSize / chunkSize) {
            for cx in 0..<(mapSize / chunkSize) {
                let key = "\(cx)_\(cy)"
                let chunkNode = SKNode()
                for ty in (cy * chunkSize)..<((cy + 1) * chunkSize) {
                    for tx in (cx * chunkSize)..<((cx + 1) * chunkSize) {
                        let type = viewModel.worldMap.tileAt(x: tx, y: ty)
                        let sprite = SKSpriteNode(texture: art.tileTexture(for: type))
                        sprite.size = CGSize(width: tileSize + 0.5, height: tileSize + 0.5)
                        sprite.position = viewModel.worldMap.worldCenter(gridX: tx, gridY: ty)
                        chunkNode.addChild(sprite)
                    }
                }
                mapLayer.addChild(chunkNode)
                chunkNodes[key] = chunkNode
            }
        }
    }

    private func setupPlayer() {
        playerNode.removeAllChildren()
        let shadow = SKSpriteNode(texture: ProceduralArt.shared.shadowTexture)
        shadow.position = CGPoint(x: 0, y: -22)
        playerNode.addChild(shadow)

        playerSprite.zPosition = 10
        playerNode.addChild(playerSprite)
        playerNode.zPosition = 20
        entityLayer.addChild(playerNode)
    }

    private func setupNPCs() {
        npcNodes.forEach { $0.1.removeFromParent() }
        npcNodes.removeAll()

        for npc in viewModel.worldMap.npcs {
            let node = SKNode()
            node.position = viewModel.worldMap.worldCenter(gridX: npc.gridX, gridY: npc.gridY)
            node.zPosition = 15

            let shadow = SKSpriteNode(texture: ProceduralArt.shared.shadowTexture)
            shadow.position = CGPoint(x: 0, y: -22)
            node.addChild(shadow)

            let sprite = SKSpriteNode(texture: ProceduralArt.shared.npcTexture(for: npc.kind))
            node.addChild(sprite)

            // Gentle floating label
            let label = SKLabelNode(text: npc.kind.name)
            label.fontName = "AvenirNext-DemiBold"
            label.fontSize = 11
            label.fontColor = (npc.kind == .altar || npc.kind == .fountain) ? .cyan : UIColor(red: 1, green: 0.92, blue: 0.6, alpha: 1)
            label.position = CGPoint(x: 0, y: 32)
            node.addChild(label)

            if npc.kind == .fountain || npc.kind == .altar {
                let pulse = SKAction.repeatForever(SKAction.sequence([
                    SKAction.scale(to: 1.07, duration: 1.1),
                    SKAction.scale(to: 0.96, duration: 1.1)
                ]))
                sprite.run(pulse)
            }

            entityLayer.addChild(node)
            npcNodes.append((npc, node))
        }
    }

    func resetToSaveData() {
        let startPos = CGPoint(
            x: (CGFloat(viewModel.saveData.playerGridX) + 0.5) * WorldMapData.tileSize,
            y: (CGFloat(viewModel.saveData.playerGridY) + 0.5) * WorldMapData.tileSize
        )
        playerNode.position = startPos
        cam.position = startPos

        // Rebuild enemies
        enemyNodes.forEach { $0.removeFromParent() }
        enemyNodes.removeAll()
        projectiles.forEach { $0.removeFromParent() }
        projectiles.removeAll()

        for spawn in viewModel.worldMap.enemies {
            if spawn.kind == .boss && viewModel.saveData.bossDefeated {
                continue
            }
            let e = EnemyNode(spawn: spawn)
            e.position = viewModel.worldMap.worldCenter(gridX: spawn.gridX, gridY: spawn.gridY)
            e.zPosition = 18
            entityLayer.addChild(e)
            enemyNodes.append(e)
        }

        // Rebuild collectibles
        collectibleNodes.values.forEach { $0.1.removeFromParent() }
        collectibleNodes.removeAll()

        for item in viewModel.worldMap.collectibles {
            if viewModel.saveData.openedChests.contains(item.id) || viewModel.saveData.collectedItems.contains(item.id) {
                continue
            }
            let node = SKNode()
            node.position = viewModel.worldMap.worldCenter(gridX: item.gridX, gridY: item.gridY)
            node.zPosition = 14

            let glow = SKShapeNode(circleOfRadius: 18)
            glow.strokeColor = .clear
            glow.fillColor = item.kind == .shard ? UIColor.cyan.withAlphaComponent(0.25) :
                (item.kind == .herb ? UIColor.green.withAlphaComponent(0.22) : UIColor.yellow.withAlphaComponent(0.20))
            glow.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.scale(to: 1.25, duration: 0.9),
                SKAction.scale(to: 0.85, duration: 0.9)
            ])))
            node.addChild(glow)

            let sprite = SKSpriteNode(texture: ProceduralArt.shared.collectibleTexture(for: item.kind))
            node.addChild(sprite)
            entityLayer.addChild(node)
            collectibleNodes[item.id] = (item, node)
        }

        updateVisibleChunks()
    }

    // MARK: - Main Loop
    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 { lastUpdateTime = currentTime }
        let dt = min(0.05, currentTime - lastUpdateTime)
        lastUpdateTime = currentTime

        guard !viewModel.isInMainMenu,
              !viewModel.isPaused,
              !viewModel.isGameOver,
              viewModel.activeDialogue == nil,
              !viewModel.showShop,
              !viewModel.showQuestLog,
              !viewModel.showWorldMap else {
            return
        }

        updateCooldowns(dt)
        updatePlayerMovement(dt)
        updateEnemies(dt)
        updateProjectiles(dt)
        updateNearbyPrompt()
        updateCamera(dt)
        updateVisibleChunks()
        updateAmbientParticles(dt)

        autoSaveTimer += dt
        if autoSaveTimer >= 5.0 {
            autoSaveTimer = 0
            let (gx, gy) = viewModel.worldMap.gridCoord(for: playerNode.position)
            viewModel.saveData.playerGridX = Double(gx)
            viewModel.saveData.playerGridY = Double(gy)
            viewModel.persist()
        }
    }

    private func updateCooldowns(_ dt: TimeInterval) {
        if attackCooldown > 0 { attackCooldown = max(0, attackCooldown - dt) }
        if comboResetTimer > 0 {
            comboResetTimer -= dt
            if comboResetTimer <= 0 { comboStep = 0 }
        }
        if dashCooldown > 0 {
            dashCooldown = max(0, dashCooldown - dt)
            DispatchQueue.main.async {
                self.viewModel.dashCooldownRatio = CGFloat(self.dashCooldown / self.dashMaxCooldown)
            }
        }
        if novaCooldown > 0 {
            novaCooldown = max(0, novaCooldown - dt)
            DispatchQueue.main.async {
                self.viewModel.novaCooldownRatio = CGFloat(self.novaCooldown / self.novaMaxCooldown)
            }
        }

        // Passive mana regeneration
        if viewModel.saveData.mana < viewModel.saveData.maxMana {
            manaRegenAccumulator += dt * 4.5
            if manaRegenAccumulator >= 1.0 {
                let gain = Int(manaRegenAccumulator)
                manaRegenAccumulator -= Double(gain)
                DispatchQueue.main.async {
                    self.viewModel.saveData.mana = min(self.viewModel.saveData.maxMana, self.viewModel.saveData.mana + gain)
                }
            }
        }
    }

    private func updatePlayerMovement(_ dt: TimeInterval) {
        var moveVec = CGVector.zero
        var speed: CGFloat = 205.0

        if dashActiveTimer > 0 {
            dashActiveTimer -= dt
            moveVec = dashDirection
            speed = 580.0
            afterimageTimer -= dt
            if afterimageTimer <= 0 {
                afterimageTimer = 0.045
                spawnDashAfterimage()
            }
        } else {
            let j = viewModel.joystickVector
            let len = hypot(j.dx, j.dy)
            if len > 0.08 {
                moveVec = CGVector(dx: j.dx / len, dy: j.dy / len)
                facingAngle = atan2(moveVec.dy, moveVec.dx)
                playerSprite.xScale = (moveVec.dx < -0.1) ? -1 : (moveVec.dx > 0.1 ? 1 : playerSprite.xScale)
            }
        }

        if moveVec != .zero {
            let dx = moveVec.dx * speed * CGFloat(dt)
            let dy = moveVec.dy * speed * CGFloat(dt)
            let radius: CGFloat = 14

            let tryX = CGPoint(x: playerNode.position.x + dx, y: playerNode.position.y)
            if canOccupy(point: tryX, radius: radius) {
                playerNode.position.x = tryX.x
            }
            let tryY = CGPoint(x: playerNode.position.x, y: playerNode.position.y + dy)
            if canOccupy(point: tryY, radius: radius) {
                playerNode.position.y = tryY.y
            }

            let (gx, gy) = viewModel.worldMap.gridCoord(for: playerNode.position)
            let biome = WorldMapData.biomeAt(x: gx, y: gy)
            if viewModel.currentBiome != biome {
                DispatchQueue.main.async {
                    self.viewModel.currentBiome = biome
                }
            }

            // Fog of war discovery (3x3 chunks around player)
            let cx = gx / WorldMapData.chunkSize
            let cy = gy / WorldMapData.chunkSize
            var discoveredNew = false
            for dcy in -1...1 {
                for dcx in -1...1 {
                    let nx = cx + dcx
                    let ny = cy + dcy
                    if nx >= 0, ny >= 0, nx < (WorldMapData.mapSize / WorldMapData.chunkSize), ny < (WorldMapData.mapSize / WorldMapData.chunkSize) {
                        let key = "\(nx)_\(ny)"
                        if !viewModel.saveData.discoveredChunks.contains(key) {
                            viewModel.saveData.discoveredChunks.insert(key)
                            discoveredNew = true
                        }
                    }
                }
            }
            if discoveredNew {
                DispatchQueue.main.async {
                    self.viewModel.refreshMinimap()
                }
            }
        }
    }

    private func canOccupy(point: CGPoint, radius: CGFloat) -> Bool {
        let offsets = [
            CGPoint(x: -radius, y: -radius),
            CGPoint(x: radius, y: -radius),
            CGPoint(x: -radius, y: radius),
            CGPoint(x: radius, y: radius)
        ]
        for off in offsets {
            if !viewModel.worldMap.isWalkable(worldPoint: CGPoint(x: point.x + off.x, y: point.y + off.y)) {
                return false
            }
        }
        return true
    }

    // MARK: - Combat Actions
    func performAttack() {
        guard attackCooldown <= 0 else { return }
        attackCooldown = 0.28
        comboResetTimer = 0.9
        comboStep = (comboStep % 3) + 1

        SoundManager.shared.play(.sword)
        SoundManager.shared.haptic(.light)

        // Visual slash arc
        let slash = SKSpriteNode(texture: ProceduralArt.shared.slashTexture)
        slash.zPosition = 25
        slash.zRotation = facingAngle
        slash.position = CGPoint(
            x: playerNode.position.x + cos(facingAngle) * 30,
            y: playerNode.position.y + sin(facingAngle) * 30
        )
        if comboStep == 3 {
            slash.setScale(1.35)
            slash.color = .systemYellow
            slash.colorBlendFactor = 0.45
        }
        vfxLayer.addChild(slash)
        slash.run(SKAction.sequence([
            SKAction.group([
                SKAction.fadeOut(withDuration: 0.16),
                SKAction.scale(by: 1.25, duration: 0.16)
            ]),
            SKAction.removeFromParent()
        ]))

        // Hit detection
        let mult: Double = (comboStep == 3) ? 1.4 : (comboStep == 2 ? 1.15 : 1.0)
        let dmg = Int(Double(viewModel.attackDamage) * mult)
        let reach: CGFloat = 82.0
        var hitAny = false

        for enemy in enemyNodes where !enemy.isDead {
            let dx = enemy.position.x - playerNode.position.x
            let dy = enemy.position.y - playerNode.position.y
            let dist = hypot(dx, dy)
            if dist <= reach {
                let angleToEnemy = atan2(dy, dx)
                let diff = abs(atan2(sin(angleToEnemy - facingAngle), cos(angleToEnemy - facingAngle)))
                if diff <= 1.35 || dist < 38 {
                    damageEnemy(enemy, amount: dmg, knockbackFrom: playerNode.position, force: 220)
                    hitAny = true
                }
            }
        }

        if hitAny {
            SoundManager.shared.play(.hit)
            SoundManager.shared.haptic(.medium)
            cameraShakeAmount = max(cameraShakeAmount, comboStep == 3 ? 6.5 : 3.5)
        }
    }

    func performDash() {
        guard dashCooldown <= 0 else { return }
        dashCooldown = dashMaxCooldown
        dashActiveTimer = 0.18
        let j = viewModel.joystickVector
        let len = hypot(j.dx, j.dy)
        if len > 0.1 {
            dashDirection = CGVector(dx: j.dx / len, dy: j.dy / len)
        } else {
            dashDirection = CGVector(dx: cos(facingAngle), dy: sin(facingAngle))
        }
        SoundManager.shared.play(.dash)
        SoundManager.shared.haptic(.light)
    }

    func performNova() {
        let manaCost = 25
        guard novaCooldown <= 0 else { return }
        guard viewModel.saveData.mana >= manaCost else {
            viewModel.showToast("Недостаточно маны (нужно \(manaCost))")
            return
        }

        novaCooldown = novaMaxCooldown
        DispatchQueue.main.async {
            self.viewModel.saveData.mana -= manaCost
        }

        SoundManager.shared.play(.magic)
        SoundManager.shared.haptic(.heavy)
        cameraShakeAmount = max(cameraShakeAmount, 9.0)

        let ring = SKShapeNode(circleOfRadius: 24)
        ring.position = playerNode.position
        ring.strokeColor = UIColor(red: 0.35, green: 0.88, blue: 1.0, alpha: 0.95)
        ring.fillColor = UIColor(red: 0.25, green: 0.72, blue: 1.0, alpha: 0.28)
        ring.lineWidth = 5
        ring.glowWidth = 8
        ring.zPosition = 26
        vfxLayer.addChild(ring)
        ring.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 7.2, duration: 0.32),
                SKAction.fadeOut(withDuration: 0.32)
            ]),
            SKAction.removeFromParent()
        ]))

        let dmg = viewModel.novaDamage
        for enemy in enemyNodes where !enemy.isDead {
            let dist = hypot(enemy.position.x - playerNode.position.x, enemy.position.y - playerNode.position.y)
            if dist <= 175 {
                damageEnemy(enemy, amount: dmg, knockbackFrom: playerNode.position, force: 320)
            }
        }
    }

    func performInteract() {
        guard let id = nearbyInteractableID, let kind = nearbyInteractableKind else { return }
        if kind == "npc", let npc = npcNodes.first(where: { $0.0.id == id })?.0 {
            viewModel.handleNPCInteraction(npc.kind)
        } else if kind == "collectible", let (item, node) = collectibleNodes[id] {
            collectibleNodes.removeValue(forKey: id)
            node.run(SKAction.sequence([
                SKAction.group([SKAction.scale(to: 1.5, duration: 0.18), SKAction.fadeOut(withDuration: 0.18)]),
                SKAction.removeFromParent()
            ]))

            SoundManager.shared.play(.pickup)
            SoundManager.shared.notify(.success)

            switch item.kind {
            case .chest:
                viewModel.saveData.openedChests.insert(item.id)
                let goldFound = 45
                viewModel.saveData.gold += goldFound
                viewModel.saveData.potions += 1
                viewModel.advanceQuest(.treasureHunter)
                spawnFloatingText("+\(goldFound) золота, +1 зелье", color: .systemYellow, atPlayer: true)
                viewModel.showToast("Сундук открыт! +\(goldFound) золота и зелье.")

            case .shard:
                viewModel.saveData.collectedItems.insert(item.id)
                viewModel.saveData.shardsCollected += 1
                viewModel.advanceQuest(.gatherShards)
                spawnFloatingText("Осколок Эфира!", color: .cyan, atPlayer: true)
                viewModel.showToast("Найден Осколок Эфира (\(viewModel.saveData.shardsCollected)/3)!")

            case .herb:
                viewModel.saveData.collectedItems.insert(item.id)
                viewModel.advanceQuest(.alchemistHerbs)
                spawnFloatingText("Лунный цветок!", color: .systemGreen, atPlayer: true)
                viewModel.showToast("Собран Светящийся Цветок (\(viewModel.progress(for: .alchemistHerbs))/4)")
            }
            viewModel.persist()
        }
    }

    // MARK: - Enemy AI & Combat
    private func updateEnemies(_ dt: TimeInterval) {
        var bossVisible = false

        for enemy in enemyNodes {
            if enemy.isDead {
                if enemy.spawn.kind != .boss {
                    enemy.respawnTimer -= dt
                    if enemy.respawnTimer <= 0 {
                        enemy.isDead = false
                        enemy.isHidden = false
                        enemy.currentHP = enemy.spawn.kind.maxHP
                        enemy.position = viewModel.worldMap.worldCenter(gridX: enemy.spawn.gridX, gridY: enemy.spawn.gridY)
                        enemy.updateHPBar()
                    }
                }
                continue
            }

            if enemy.hitFlashTimer > 0 {
                enemy.hitFlashTimer -= dt
                if enemy.hitFlashTimer <= 0 {
                    enemy.sprite.colorBlendFactor = 0
                }
            }

            // Knockback decay
            if hypot(enemy.knockbackVel.dx, enemy.knockbackVel.dy) > 5 {
                let kx = enemy.position.x + enemy.knockbackVel.dx * CGFloat(dt)
                let ky = enemy.position.y + enemy.knockbackVel.dy * CGFloat(dt)
                if canOccupy(point: CGPoint(x: kx, y: enemy.position.y), radius: 14) {
                    enemy.position.x = kx
                }
                if canOccupy(point: CGPoint(x: enemy.position.x, y: ky), radius: 14) {
                    enemy.position.y = ky
                }
                enemy.knockbackVel.dx *= 0.85
                enemy.knockbackVel.dy *= 0.85
            }

            if enemy.attackCooldown > 0 {
                enemy.attackCooldown -= dt
            }

            let dx = playerNode.position.x - enemy.position.x
            let dy = playerNode.position.y - enemy.position.y
            let dist = hypot(dx, dy)

            if enemy.spawn.kind == .boss && dist < 500 {
                bossVisible = true
                let hp = enemy.currentHP
                let maxHP = enemy.spawn.kind.maxHP
                if viewModel.bossHP != hp {
                    DispatchQueue.main.async {
                        self.viewModel.bossHP = hp
                        self.viewModel.bossMaxHP = maxHP
                    }
                }
            }

            if dist <= enemy.spawn.kind.aggroRange {
                if dist > enemy.spawn.kind.attackRange {
                    let nx = dx / max(1, dist)
                    let ny = dy / max(1, dist)
                    let spd = enemy.spawn.kind.speed * CGFloat(dt)
                    let tryX = CGPoint(x: enemy.position.x + nx * spd, y: enemy.position.y)
                    if canOccupy(point: tryX, radius: 14) {
                        enemy.position.x = tryX.x
                    }
                    let tryY = CGPoint(x: enemy.position.x, y: enemy.position.y + ny * spd)
                    if canOccupy(point: tryY, radius: 14) {
                        enemy.position.y = tryY.y
                    }
                    enemy.sprite.xScale = (nx < -0.1) ? -1 : (nx > 0.1 ? 1 : enemy.sprite.xScale)
                } else if enemy.attackCooldown <= 0 {
                    enemy.attackCooldown = (enemy.spawn.kind == .boss) ? 1.25 : 1.05
                    if dashActiveTimer <= 0 {
                        viewModel.takeDamage(enemy.spawn.kind.damage)
                        cameraShakeAmount = max(cameraShakeAmount, 5.5)
                    }
                }

                // Boss radial fireball volley
                if enemy.spawn.kind == .boss {
                    enemy.specialCooldown -= dt
                    if enemy.specialCooldown <= 0 {
                        enemy.specialCooldown = 4.2
                        fireBossVolley(from: enemy.position)
                    }
                }
            }
        }

        if !bossVisible && viewModel.bossHP != nil {
            DispatchQueue.main.async {
                self.viewModel.bossHP = nil
            }
        }
    }

    private func fireBossVolley(from origin: CGPoint) {
        let count = 8
        for i in 0..<count {
            let ang = (CGFloat(i) / CGFloat(count)) * .pi * 2.0
            let vel = CGVector(dx: cos(ang) * 190, dy: sin(ang) * 190)
            let proj = ProjectileNode(velocity: vel, damage: 22)
            proj.position = origin
            proj.zPosition = 24
            vfxLayer.addChild(proj)
            projectiles.append(proj)
        }
    }

    private func updateProjectiles(_ dt: TimeInterval) {
        var remaining: [ProjectileNode] = []
        for proj in projectiles {
            proj.life -= dt
            proj.position.x += proj.velocity.dx * CGFloat(dt)
            proj.position.y += proj.velocity.dy * CGFloat(dt)

            let dist = hypot(proj.position.x - playerNode.position.x, proj.position.y - playerNode.position.y)
            if dist < 24 && dashActiveTimer <= 0 {
                viewModel.takeDamage(proj.damage)
                proj.removeFromParent()
                continue
            }

            if proj.life <= 0 || !viewModel.worldMap.isWalkable(worldPoint: proj.position) {
                proj.removeFromParent()
                continue
            }
            remaining.append(proj)
        }
        projectiles = remaining
    }

    private func damageEnemy(_ enemy: EnemyNode, amount: Int, knockbackFrom origin: CGPoint, force: CGFloat) {
        enemy.currentHP -= amount
        enemy.hitFlashTimer = 0.12
        enemy.sprite.color = .white
        enemy.sprite.colorBlendFactor = 0.75
        enemy.updateHPBar()

        let dx = enemy.position.x - origin.x
        let dy = enemy.position.y - origin.y
        let len = max(1, hypot(dx, dy))
        let mult: CGFloat = (enemy.spawn.kind == .boss) ? 0.35 : 1.0
        enemy.knockbackVel = CGVector(dx: (dx / len) * force * mult, dy: (dy / len) * force * mult)

        spawnFloatingText("-\(amount)", color: .white, at: enemy.position)

        if enemy.currentHP <= 0 {
            enemy.isDead = true
            enemy.isHidden = true
            enemy.respawnTimer = 45.0
            spawnDeathParticles(at: enemy.position, color: enemy.spawn.kind == .boss ? .orange : .purple)

            let gold = enemy.spawn.kind.goldReward
            let xp = enemy.spawn.kind.xpReward
            DispatchQueue.main.async {
                self.viewModel.saveData.gold += gold
                self.viewModel.grantXP(xp)

                switch enemy.spawn.kind {
                case .goblin:
                    self.viewModel.advanceQuest(.clearWoods)
                case .skeleton:
                    self.viewModel.advanceQuest(.slayKnights)
                case .imp:
                    self.viewModel.advanceQuest(.huntImps)
                case .boss:
                    self.viewModel.saveData.bossDefeated = true
                    self.viewModel.bossHP = nil
                    self.viewModel.advanceQuest(.defeatBoss)
                    self.viewModel.isVictory = true
                case .slime:
                    break
                }
            }
        }
    }

    // MARK: - Interaction Prompt & Camera
    private func updateNearbyPrompt() {
        var foundID: String?
        var foundKind: String?
        var prompt: InteractionPrompt?

        for (npc, node) in npcNodes {
            let dist = hypot(node.position.x - playerNode.position.x, node.position.y - playerNode.position.y)
            if dist < 68 {
                foundID = npc.id
                foundKind = "npc"
                prompt = InteractionPrompt(
                    id: npc.id,
                    title: npc.kind.name,
                    subtitle: npc.kind == .fountain ? "Восстановить HP и Ману" : "Нажмите для взаимодействия",
                    icon: npc.kind == .blacksmith ? "hammer.fill" : (npc.kind == .fountain ? "drop.fill" : "bubble.left.fill")
                )
                break
            }
        }

        if prompt == nil {
            for (id, (item, node)) in collectibleNodes {
                let dist = hypot(node.position.x - playerNode.position.x, node.position.y - playerNode.position.y)
                if dist < 56 {
                    foundID = id
                    foundKind = "collectible"
                    let title = item.kind == .chest ? "Древний сундук" : (item.kind == .shard ? "Осколок Эфира" : "Лунный цветок")
                    prompt = InteractionPrompt(id: id, title: title, subtitle: "Собрать", icon: "hand.tap.fill")
                    break
                }
            }
        }

        nearbyInteractableID = foundID
        nearbyInteractableKind = foundKind
        if viewModel.nearbyPrompt != prompt {
            DispatchQueue.main.async {
                self.viewModel.nearbyPrompt = prompt
            }
        }
    }

    private func updateCamera(_ dt: TimeInterval) {
        let lerp: CGFloat = min(1.0, CGFloat(dt) * 8.0)
        cam.position.x += (playerNode.position.x - cam.position.x) * lerp
        cam.position.y += (playerNode.position.y - cam.position.y) * lerp

        if cameraShakeAmount > 0.2 {
            cam.position.x += CGFloat.random(in: -cameraShakeAmount...cameraShakeAmount)
            cam.position.y += CGFloat.random(in: -cameraShakeAmount...cameraShakeAmount)
            cameraShakeAmount *= 0.82
        } else {
            cameraShakeAmount = 0
        }
    }

    private func updateVisibleChunks() {
        let (gx, gy) = viewModel.worldMap.gridCoord(for: cam.position)
        let cx = gx / WorldMapData.chunkSize
        let cy = gy / WorldMapData.chunkSize
        for (key, node) in chunkNodes {
            let parts = key.split(separator: "_")
            if parts.count == 2, let kx = Int(parts[0]), let ky = Int(parts[1]) {
                node.isHidden = abs(kx - cx) > 2 || abs(ky - cy) > 2
            }
        }
    }

    // MARK: - VFX Helpers
    private func spawnDashAfterimage() {
        let ghost = SKSpriteNode(texture: playerSprite.texture)
        ghost.position = playerNode.position
        ghost.xScale = playerSprite.xScale
        ghost.color = .cyan
        ghost.colorBlendFactor = 0.8
        ghost.alpha = 0.55
        ghost.zPosition = 17
        vfxLayer.addChild(ghost)
        ghost.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.22), SKAction.removeFromParent()]))
    }

    func spawnFloatingText(_ text: String, color: UIColor, atPlayer: Bool = false, at point: CGPoint = .zero) {
        let pos = atPlayer ? CGPoint(x: playerNode.position.x, y: playerNode.position.y + 32) : CGPoint(x: point.x, y: point.y + 24)
        let label = SKLabelNode(text: text)
        label.fontName = "AvenirNext-Bold"
        label.fontSize = 15
        label.fontColor = color
        label.position = pos
        label.zPosition = 40
        vfxLayer.addChild(label)
        label.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 28, duration: 0.75),
                SKAction.fadeOut(withDuration: 0.75)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func spawnLevelUpEffect() {
        let ring = SKShapeNode(circleOfRadius: 18)
        ring.position = playerNode.position
        ring.strokeColor = .systemYellow
        ring.fillColor = UIColor.systemYellow.withAlphaComponent(0.25)
        ring.lineWidth = 4
        ring.zPosition = 30
        vfxLayer.addChild(ring)
        ring.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 5.5, duration: 0.55), SKAction.fadeOut(withDuration: 0.55)]),
            SKAction.removeFromParent()
        ]))
    }

    private func spawnDeathParticles(at pos: CGPoint, color: UIColor) {
        for _ in 0..<10 {
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 3...6))
            dot.fillColor = color
            dot.strokeColor = .clear
            dot.position = pos
            dot.zPosition = 30
            vfxLayer.addChild(dot)
            let dx = CGFloat.random(in: -45...45)
            let dy = CGFloat.random(in: -45...45)
            dot.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: dx, y: dy, duration: 0.45), SKAction.fadeOut(withDuration: 0.45)]),
                SKAction.removeFromParent()
            ]))
        }
    }

    private func updateAmbientParticles(_ dt: TimeInterval) {
        ambientParticleTimer -= dt
        if ambientParticleTimer <= 0 {
            ambientParticleTimer = 0.35
            let offsetX = CGFloat.random(in: -320...320)
            let offsetY = CGFloat.random(in: -200...200)
            let mote = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.5...3.0))
            let isAshen = viewModel.currentBiome == .ashen || viewModel.currentBiome == .citadel
            mote.fillColor = isAshen ? UIColor.orange.withAlphaComponent(0.65) : UIColor(red: 0.65, green: 1.0, blue: 0.75, alpha: 0.55)
            mote.strokeColor = .clear
            mote.position = CGPoint(x: cam.position.x + offsetX, y: cam.position.y + offsetY)
            mote.zPosition = 28
            vfxLayer.addChild(mote)
            mote.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: CGFloat.random(in: -20...20), y: CGFloat.random(in: 18...42), duration: 1.8),
                    SKAction.fadeOut(withDuration: 1.8)
                ]),
                SKAction.removeFromParent()
            ]))
        }
    }
}
