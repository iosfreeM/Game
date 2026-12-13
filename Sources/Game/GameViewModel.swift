import Foundation
import SwiftUI
import Combine

final class GameViewModel: ObservableObject {
    private static let saveKey = "aetherfall_save_v1"

    @Published var saveData: SaveData
    @Published var isInMainMenu: Bool = true
    @Published var currentBiome: BiomeType = .village
    @Published var nearbyPrompt: InteractionPrompt?
    @Published var toastMessage: String?
    @Published var activeDialogue: DialogueData?
    @Published var showShop: Bool = false
    @Published var showQuestLog: Bool = false
    @Published var showWorldMap: Bool = false
    @Published var isPaused: Bool = false
    @Published var isGameOver: Bool = false
    @Published var isVictory: Bool = false

    @Published var dashCooldownRatio: CGFloat = 0
    @Published var novaCooldownRatio: CGFloat = 0
    @Published var minimapImage: UIImage?

    @Published var bossHP: Int?
    @Published var bossMaxHP: Int?

    let worldMap = WorldMapData()
    weak var scene: GameScene?
    var joystickVector: CGVector = .zero

    private var toastWorkItem: DispatchWorkItem?

    var hasExistingSave: Bool {
        UserDefaults.standard.data(forKey: Self.saveKey) != nil
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.saveKey),
           let decoded = try? JSONDecoder().decode(SaveData.self, from: data) {
            self.saveData = decoded
        } else {
            self.saveData = SaveData.fresh()
        }
        SoundManager.shared.isEnabled = saveData.soundEnabled
        refreshMinimap()
    }

    func startNewGame() {
        saveData = SaveData.fresh()
        persist()
        isGameOver = false
        isVictory = false
        isPaused = false
        isInMainMenu = false
        refreshMinimap()
        scene?.resetToSaveData()
        showToast("Добро пожаловать в Оукхейвен! Поговорите со Старейшиной.")
    }

    func continueGame() {
        isGameOver = false
        isVictory = false
        isPaused = false
        isInMainMenu = false
        refreshMinimap()
        scene?.resetToSaveData()
    }

    func persist() {
        if let encoded = try? JSONEncoder().encode(saveData) {
            UserDefaults.standard.set(encoded, forKey: Self.saveKey)
        }
    }

    func refreshMinimap() {
        minimapImage = worldMap.renderMinimapImage(discoveredChunks: saveData.discoveredChunks)
    }

    func toggleSound() {
        saveData.soundEnabled.toggle()
        SoundManager.shared.isEnabled = saveData.soundEnabled
        persist()
    }

    func showToast(_ message: String) {
        toastWorkItem?.cancel()
        toastMessage = message
        let item = DispatchWorkItem { [weak self] in
            self?.toastMessage = nil
        }
        toastWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8, execute: item)
    }

    // MARK: - Player Combat Stats
    var attackDamage: Int {
        18 + (saveData.level - 1) * 4 + (saveData.swordLevel - 1) * 10
    }

    var damageReduction: Int {
        (saveData.armorLevel - 1) * 3
    }

    var novaDamage: Int {
        42 + (saveData.level - 1) * 6 + (saveData.magicLevel - 1) * 16
    }

    // MARK: - Controls Forwarding
    func triggerAttack() {
        guard !isPaused && !isGameOver && activeDialogue == nil && !showShop else { return }
        scene?.performAttack()
    }

    func triggerDash() {
        guard !isPaused && !isGameOver && activeDialogue == nil && !showShop else { return }
        scene?.performDash()
    }

    func triggerNova() {
        guard !isPaused && !isGameOver && activeDialogue == nil && !showShop else { return }
        scene?.performNova()
    }

    func triggerPotion() {
        guard !isPaused && !isGameOver && activeDialogue == nil && !showShop else { return }
        usePotion()
    }

    func triggerInteract() {
        guard !isPaused && !isGameOver else { return }
        scene?.performInteract()
    }

    func usePotion() {
        guard saveData.potions > 0 else {
            showToast("Зелья закончились! Купите у Алхимика или отдохните у Фонтана.")
            return
        }
        guard saveData.hp < saveData.maxHP else {
            showToast("Здоровье уже полное")
            return
        }
        saveData.potions -= 1
        let healAmt = max(45, saveData.maxHP / 2)
        saveData.hp = min(saveData.maxHP, saveData.hp + healAmt)
        SoundManager.shared.play(.heal)
        SoundManager.shared.haptic(.light)
        scene?.spawnFloatingText("+\(healAmt) HP", color: .systemGreen, atPlayer: true)
        persist()
    }

    func grantXP(_ amount: Int) {
        saveData.xp += amount
        while saveData.xp >= saveData.xpToNext {
            saveData.xp -= saveData.xpToNext
            saveData.level += 1
            saveData.xpToNext = Int(Double(saveData.xpToNext) * 1.35)
            saveData.maxHP += 25
            saveData.maxMana += 12
            saveData.hp = saveData.maxHP
            saveData.mana = saveData.maxMana
            SoundManager.shared.play(.levelUp)
            SoundManager.shared.notify(.success)
            scene?.spawnLevelUpEffect()
            showToast("Новый уровень \(saveData.level)! Характеристики повышены.")
        }
        persist()
    }

    func takeDamage(_ rawAmount: Int) {
        let dmg = max(2, rawAmount - damageReduction)
        saveData.hp = max(0, saveData.hp - dmg)
        SoundManager.shared.play(.hurt)
        SoundManager.shared.haptic(.heavy)
        scene?.spawnFloatingText("-\(dmg)", color: .systemRed, atPlayer: true)
        if saveData.hp <= 0 {
            isGameOver = true
        }
        persist()
    }

    func respawnAtVillage() {
        saveData.playerGridX = 12.0
        saveData.playerGridY = 12.0
        saveData.hp = saveData.maxHP
        saveData.mana = saveData.maxMana
        isGameOver = false
        bossHP = nil
        persist()
        scene?.resetToSaveData()
        showToast("Вы возродились у Фонтана Жизни в Оукхейвене.")
    }

    // MARK: - Quests
    func progress(for quest: QuestID) -> Int {
        if saveData.completedQuests.contains(quest.rawValue) {
            return quest.targetCount
        }
        return saveData.questProgress[quest.rawValue] ?? 0
    }

    func isCompleted(_ quest: QuestID) -> Bool {
        saveData.completedQuests.contains(quest.rawValue)
    }

    func advanceQuest(_ quest: QuestID, by amount: Int = 1) {
        guard !isCompleted(quest) else { return }
        let current = saveData.questProgress[quest.rawValue] ?? 0
        let updated = min(quest.targetCount, current + amount)
        saveData.questProgress[quest.rawValue] = updated

        if updated >= quest.targetCount {
            saveData.completedQuests.insert(quest.rawValue)
            saveData.gold += quest.rewardGold
            grantXP(quest.rewardXP)
            SoundManager.shared.play(.quest)
            SoundManager.shared.notify(.success)
            showToast("Задание выполнено: «\(quest.title)»! +\(quest.rewardGold) золота")
        }
        persist()
    }

    var primaryActiveQuest: QuestID? {
        let mainOrder: [QuestID] = [.talkElder, .clearWoods, .gatherShards, .slayKnights, .defeatBoss]
        if let nextMain = mainOrder.first(where: { !isCompleted($0) }) {
            return nextMain
        }
        return QuestID.allCases.first(where: { !isCompleted($0) })
    }

    // MARK: - NPC & World Interactions
    func handleNPCInteraction(_ kind: NPCKind) {
        switch kind {
        case .elder:
            if !isCompleted(.talkElder) {
                advanceQuest(.talkElder)
                activeDialogue = DialogueData(
                    speaker: kind.name,
                    role: kind.roleTitle,
                    lines: [
                        "Наконец-то ты очнулся, странник! Тень Малакора снова сгущается над Элдорией.",
                        "Сначала очисти Шепчущий Лес к востоку от деревни от гоблинов, а затем собери 3 синих Осколка Эфира.",
                        "Кузнец Торн и Алхимик Лира на площади помогут тебе подготовиться к походу."
                    ],
                    npcKind: .elder
                )
            } else if !isCompleted(.defeatBoss) {
                activeDialogue = DialogueData(
                    speaker: kind.name,
                    role: kind.roleTitle,
                    lines: [
                        "Осколков собрано: \(saveData.shardsCollected)/3. Когда активируешь Алтарь в Затопленных Руинах, ступай на северо-восток — в Цитадель Малакора.",
                        "Если ранят — возвращайся к Фонтану Жизни на юге площади."
                    ],
                    npcKind: .elder
                )
            } else {
                activeDialogue = DialogueData(
                    speaker: kind.name,
                    role: kind.roleTitle,
                    lines: [
                        "Слава тебе, герой! Малакор повержен, и свет Эфира снова сияет над Элдорией!"
                    ],
                    npcKind: .elder
                )
            }

        case .blacksmith:
            showShop = true

        case .alchemist:
            if !isCompleted(.alchemistHerbs) {
                let herbs = progress(for: .alchemistHerbs)
                activeDialogue = DialogueData(
                    speaker: kind.name,
                    role: kind.roleTitle,
                    lines: [
                        "Приветствую! Мне нужны 4 Светящихся Цветка из Шепчущего Леса (собрано: \(herbs)/4).",
                        "А если нужны зелья здоровья или усиление магии — загляни в мою лавку!"
                    ],
                    npcKind: .alchemist
                )
            } else {
                showShop = true
            }

        case .fountain:
            saveData.hp = saveData.maxHP
            saveData.mana = saveData.maxMana
            SoundManager.shared.play(.heal)
            SoundManager.shared.notify(.success)
            scene?.spawnFloatingText("Силы восстановлены!", color: .cyan, atPlayer: true)
            showToast("Фонтан Жизни полностью восстановил здоровье и ману.")
            persist()

        case .altar:
            if saveData.altarActivated {
                showToast("Алтарь Эфира уже пробуждён и дарует вам свою силу.")
            } else if saveData.shardsCollected >= 3 {
                saveData.altarActivated = true
                saveData.maxHP += 30
                saveData.maxMana += 20
                saveData.hp = saveData.maxHP
                saveData.mana = saveData.maxMana
                advanceQuest(.gatherShards)
                SoundManager.shared.play(.levelUp)
                scene?.spawnLevelUpEffect()
                activeDialogue = DialogueData(
                    speaker: kind.name,
                    role: kind.roleTitle,
                    lines: [
                        "Три Осколка Эфира слились воедино! Древняя печать снята.",
                        "Твоё максимальное здоровье (+30) и мана (+20) увеличены навсегда. Теперь ты готов сразиться с Малакором в Цитадели!"
                    ],
                    npcKind: .altar
                )
            } else {
                activeDialogue = DialogueData(
                    speaker: kind.name,
                    role: kind.roleTitle,
                    lines: [
                        "Древний Алтарь безмолвствует. Требуется 3 Осколка Эфира (у тебя сейчас \(saveData.shardsCollected)/3).",
                        "Ищи синие кристаллы в Шепчущем Лесу и Затопленных Руинах."
                    ],
                    npcKind: .altar
                )
            }
        }
    }

    // MARK: - Upgrades & Shop
    func swordUpgradeCost() -> Int { 45 * saveData.swordLevel }
    func armorUpgradeCost() -> Int { 40 * saveData.armorLevel }
    func magicUpgradeCost() -> Int { 50 * saveData.magicLevel }
    let potionCost = 25

    func upgradeSword() {
        let cost = swordUpgradeCost()
        guard saveData.gold >= cost else { showToast("Недостаточно золота!"); return }
        saveData.gold -= cost
        saveData.swordLevel += 1
        SoundManager.shared.play(.quest)
        persist()
    }

    func upgradeArmor() {
        let cost = armorUpgradeCost()
        guard saveData.gold >= cost else { showToast("Недостаточно золота!"); return }
        saveData.gold -= cost
        saveData.armorLevel += 1
        saveData.maxHP += 20
        saveData.hp = min(saveData.maxHP, saveData.hp + 20)
        SoundManager.shared.play(.quest)
        persist()
    }

    func upgradeMagic() {
        let cost = magicUpgradeCost()
        guard saveData.gold >= cost else { showToast("Недостаточно золота!"); return }
        saveData.gold -= cost
        saveData.magicLevel += 1
        saveData.maxMana += 15
        saveData.mana = min(saveData.maxMana, saveData.mana + 15)
        SoundManager.shared.play(.quest)
        persist()
    }

    func buyPotion() {
        guard saveData.gold >= potionCost else { showToast("Недостаточно золота!"); return }
        saveData.gold -= potionCost
        saveData.potions += 1
        SoundManager.shared.play(.pickup)
        persist()
    }
}
