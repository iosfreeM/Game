import Foundation
import UIKit
import CoreGraphics

enum BiomeType: String, Codable, CaseIterable {
    case village
    case woods
    case ruins
    case ashen
    case citadel

    var displayName: String {
        switch self {
        case .village: return "Деревня Оукхейвен"
        case .woods: return "Шепчущий Лес"
        case .ruins: return "Затопленные Руины"
        case .ashen: return "Пепельные Пустоши"
        case .citadel: return "Цитадель Малакора"
        }
    }

    var subtitle: String {
        switch self {
        case .village: return "Мирная гавань"
        case .woods: return "Обитель гоблинов и трав"
        case .ruins: return "Древние камни и стражи"
        case .ashen: return "Земля углей и бесов"
        case .citadel: return "Логово Пепельного Стража"
        }
    }
}

enum TileType: Int, Codable {
    case grass = 0
    case cobble = 1
    case water = 2
    case bridge = 3
    case ruinFloor = 4
    case ash = 5
    case lava = 6
    case citadelFloor = 7
    case wall = 8
    case tree = 9
    case rock = 10
    case sand = 11

    var isWalkable: Bool {
        switch self {
        case .grass, .cobble, .bridge, .ruinFloor, .ash, .citadelFloor, .sand:
            return true
        case .water, .lava, .wall, .tree, .rock:
            return false
        }
    }

    var minimapColor: UIColor {
        switch self {
        case .grass: return UIColor(red: 0.22, green: 0.52, blue: 0.28, alpha: 1)
        case .cobble: return UIColor(red: 0.62, green: 0.58, blue: 0.50, alpha: 1)
        case .water: return UIColor(red: 0.14, green: 0.42, blue: 0.68, alpha: 1)
        case .bridge: return UIColor(red: 0.56, green: 0.38, blue: 0.22, alpha: 1)
        case .ruinFloor: return UIColor(red: 0.36, green: 0.42, blue: 0.48, alpha: 1)
        case .ash: return UIColor(red: 0.26, green: 0.23, blue: 0.25, alpha: 1)
        case .lava: return UIColor(red: 0.92, green: 0.34, blue: 0.12, alpha: 1)
        case .citadelFloor: return UIColor(red: 0.20, green: 0.16, blue: 0.26, alpha: 1)
        case .wall: return UIColor(red: 0.14, green: 0.15, blue: 0.19, alpha: 1)
        case .tree: return UIColor(red: 0.11, green: 0.32, blue: 0.16, alpha: 1)
        case .rock: return UIColor(red: 0.35, green: 0.36, blue: 0.39, alpha: 1)
        case .sand: return UIColor(red: 0.76, green: 0.68, blue: 0.48, alpha: 1)
        }
    }
}

enum EnemyKind: String, Codable {
    case slime
    case goblin
    case skeleton
    case imp
    case boss

    var displayName: String {
        switch self {
        case .slime: return "Теневой Слизень"
        case .goblin: return "Лесной Гоблин"
        case .skeleton: return "Рыцарь Скелет"
        case .imp: return "Огненный Бес"
        case .boss: return "Малакор, Пепельный Страж"
        }
    }

    var maxHP: Int {
        switch self {
        case .slime: return 45
        case .goblin: return 75
        case .skeleton: return 135
        case .imp: return 110
        case .boss: return 650
        }
    }

    var damage: Int {
        switch self {
        case .slime: return 8
        case .goblin: return 14
        case .skeleton: return 22
        case .imp: return 20
        case .boss: return 34
        }
    }

    var speed: CGFloat {
        switch self {
        case .slime: return 65
        case .goblin: return 105
        case .skeleton: return 88
        case .imp: return 120
        case .boss: return 95
        }
    }

    var aggroRange: CGFloat {
        switch self {
        case .slime: return 210
        case .goblin: return 260
        case .skeleton: return 290
        case .imp: return 310
        case .boss: return 420
        }
    }

    var attackRange: CGFloat {
        switch self {
        case .boss: return 68
        default: return 44
        }
    }

    var xpReward: Int {
        switch self {
        case .slime: return 18
        case .goblin: return 32
        case .skeleton: return 60
        case .imp: return 55
        case .boss: return 400
        }
    }

    var goldReward: Int {
        switch self {
        case .slime: return 8
        case .goblin: return 16
        case .skeleton: return 30
        case .imp: return 26
        case .boss: return 300
        }
    }
}

enum NPCKind: String, Codable {
    case elder
    case blacksmith
    case alchemist
    case fountain
    case altar

    var name: String {
        switch self {
        case .elder: return "Старейшина Роуэн"
        case .blacksmith: return "Кузнец Торн"
        case .alchemist: return "Алхимик Лира"
        case .fountain: return "Фонтан Жизни"
        case .altar: return "Алтарь Эфира"
        }
    }

    var roleTitle: String {
        switch self {
        case .elder: return "Хранитель Оукхейвена"
        case .blacksmith: return "Мастер клинка и брони"
        case .alchemist: return "Травница и зельевар"
        case .fountain: return "Восстановление сил"
        case .altar: return "Древняя святыня"
        }
    }
}

enum QuestID: String, CaseIterable, Codable, Identifiable {
    case talkElder
    case clearWoods
    case gatherShards
    case slayKnights
    case defeatBoss
    case alchemistHerbs
    case huntImps
    case treasureHunter

    var id: String { rawValue }

    var isMain: Bool {
        switch self {
        case .talkElder, .clearWoods, .gatherShards, .slayKnights, .defeatBoss:
            return true
        case .alchemistHerbs, .huntImps, .treasureHunter:
            return false
        }
    }

    var title: String {
        switch self {
        case .talkElder: return "Пробуждение"
        case .clearWoods: return "Угроза в чаще"
        case .gatherShards: return "Осколки Эфира"
        case .slayKnights: return "Стражи прошлого"
        case .defeatBoss: return "Падение Малакора"
        case .alchemistHerbs: return "Лунные травы"
        case .huntImps: return "Искры Пепла"
        case .treasureHunter: return "Клады Элдории"
        }
    }

    var description: String {
        switch self {
        case .talkElder: return "Поговорите со Старейшиной Роуэном в центре Оукхейвена."
        case .clearWoods: return "Победите 5 Лесных Гоблинов в Шепчущем Лесу к востоку от деревни."
        case .gatherShards: return "Найдите 3 синих Осколка Эфира и активируйте Алтарь в Затопленных Руинах."
        case .slayKnights: return "Одолейте 3 Рыцарей Скелетов в Затопленных Руинах."
        case .defeatBoss: return "Отправляйтесь в Цитадель на северо-востоке и победите Малакора."
        case .alchemistHerbs: return "Соберите 4 Светящихся Цветка в лесу для Алхимика Лиры."
        case .huntImps: return "Уничтожьте 4 Огненных Бесов в Пепельных Пустошах."
        case .treasureHunter: return "Найдите и откройте 3 Древних Сундука на карте."
        }
    }

    var targetCount: Int {
        switch self {
        case .talkElder: return 1
        case .clearWoods: return 5
        case .gatherShards: return 4 // 3 shards + 1 altar activation
        case .slayKnights: return 3
        case .defeatBoss: return 1
        case .alchemistHerbs: return 4
        case .huntImps: return 4
        case .treasureHunter: return 3
        }
    }

    var rewardGold: Int {
        switch self {
        case .talkElder: return 30
        case .clearWoods: return 80
        case .gatherShards: return 140
        case .slayKnights: return 160
        case .defeatBoss: return 500
        case .alchemistHerbs: return 75
        case .huntImps: return 130
        case .treasureHunter: return 110
        }
    }

    var rewardXP: Int {
        switch self {
        case .talkElder: return 30
        case .clearWoods: return 110
        case .gatherShards: return 180
        case .slayKnights: return 200
        case .defeatBoss: return 500
        case .alchemistHerbs: return 90
        case .huntImps: return 150
        case .treasureHunter: return 120
        }
    }
}

enum CollectibleKind: String, Codable {
    case chest
    case shard
    case herb
}

struct WorldCollectible: Identifiable, Codable {
    let id: String
    let kind: CollectibleKind
    let gridX: Int
    let gridY: Int
}

struct EnemySpawn: Identifiable, Codable {
    let id: String
    let kind: EnemyKind
    let gridX: Int
    let gridY: Int
}

struct NPCSpawn: Identifiable, Codable {
    let id: String
    let kind: NPCKind
    let gridX: Int
    let gridY: Int
}

struct InteractionPrompt: Equatable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
}

struct DialogueData: Identifiable {
    let id = UUID()
    let speaker: String
    let role: String
    let lines: [String]
    let npcKind: NPCKind
}

struct SaveData: Codable {
    var playerGridX: Double
    var playerGridY: Double
    var hp: Int
    var maxHP: Int
    var mana: Int
    var maxMana: Int
    var level: Int
    var xp: Int
    var xpToNext: Int
    var gold: Int
    var potions: Int
    var swordLevel: Int
    var armorLevel: Int
    var magicLevel: Int
    var shardsCollected: Int
    var altarActivated: Bool
    var openedChests: Set<String>
    var collectedItems: Set<String>
    var questProgress: [String: Int]
    var completedQuests: Set<String>
    var bossDefeated: Bool
    var discoveredChunks: Set<String>
    var soundEnabled: Bool

    static func fresh() -> SaveData {
        SaveData(
            playerGridX: 12.0,
            playerGridY: 12.0,
            hp: 120,
            maxHP: 120,
            mana: 80,
            maxMana: 80,
            level: 1,
            xp: 0,
            xpToNext: 100,
            gold: 40,
            potions: 3,
            swordLevel: 1,
            armorLevel: 1,
            magicLevel: 1,
            shardsCollected: 0,
            altarActivated: false,
            openedChests: [],
            collectedItems: [],
            questProgress: [:],
            completedQuests: [],
            bossDefeated: false,
            discoveredChunks: ["1_1", "2_1", "1_2"],
            soundEnabled: true
        )
    }
}
