import SwiftUI

struct MainMenuOverlay: View {
    @ObservedObject var viewModel: GameViewModel

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.07, blue: 0.16), Color(red: 0.10, green: 0.16, blue: 0.30)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                VStack(spacing: 6) {
                    Text("AETHERFALL")
                        .font(.system(size: 42, weight: .black, design: .serif))
                        .foregroundStyle(
                            LinearGradient(colors: [.cyan, .white, .yellow], startPoint: .leading, endPoint: .trailing)
                        )
                        .shadow(color: .cyan.opacity(0.5), radius: 12)

                    Text("Осколки Элдории • Офлайн Action-RPG")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.75))
                }

                VStack(spacing: 12) {
                    if viewModel.hasExistingSave {
                        Button {
                            viewModel.continueGame()
                        } label: {
                            Label("Продолжить (Ур. \(viewModel.saveData.level))", systemImage: "play.fill")
                                .font(.system(size: 17, weight: .bold))
                                .frame(width: 260, height: 46)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.cyan))
                                .foregroundColor(.black)
                        }
                    }

                    Button {
                        viewModel.startNewGame()
                    } label: {
                        Label("Новая игра", systemImage: "sparkles")
                            .font(.system(size: 16, weight: .bold))
                            .frame(width: 260, height: 44)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.14)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.cyan.opacity(0.5), lineWidth: 1))
                            .foregroundColor(.white)
                    }
                }

                Text("5 биомов • 8 заданий • Босс Цитадели • 100% офлайн")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding()
        }
    }
}

struct WorldMapModal: View {
    @ObservedObject var viewModel: GameViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()

            VStack(spacing: 12) {
                HStack {
                    Text("Карта Элдории")
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        viewModel.showWorldMap = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }

                HStack(spacing: 18) {
                    if let img = viewModel.minimapImage {
                        GeometryReader { geo in
                            let side = min(geo.size.width, geo.size.height)
                            ZStack(alignment: .topLeading) {
                                Image(uiImage: img)
                                    .resizable()
                                    .interpolation(.none)
                                    .frame(width: side, height: side)
                                    .cornerRadius(10)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cyan.opacity(0.6), lineWidth: 2))

                                // Player dot
                                let px = CGFloat(viewModel.saveData.playerGridX) / CGFloat(WorldMapData.mapSize) * side
                                let py = (1.0 - CGFloat(viewModel.saveData.playerGridY) / CGFloat(WorldMapData.mapSize)) * side
                                Circle()
                                    .fill(Color.yellow)
                                    .frame(width: 10, height: 10)
                                    .overlay(Circle().stroke(Color.black, lineWidth: 1.5))
                                    .position(x: px, y: py)

                                // Boss marker
                                if !viewModel.saveData.bossDefeated {
                                    let bx = 60.0 / CGFloat(WorldMapData.mapSize) * side
                                    let by = (1.0 - 62.0 / CGFloat(WorldMapData.mapSize)) * side
                                    Image(systemName: "flame.fill")
                                        .font(.system(size: 13))
                                        .foregroundColor(.red)
                                        .position(x: bx, y: by)
                                }

                                // Altar marker
                                let ax = 16.0 / CGFloat(WorldMapData.mapSize) * side
                                let ay = (1.0 - 54.0 / CGFloat(WorldMapData.mapSize)) * side
                                Image(systemName: "sparkle")
                                    .font(.system(size: 12))
                                    .foregroundColor(.cyan)
                                    .position(x: ax, y: ay)
                            }
                            .frame(width: side, height: side)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                        .frame(width: 240, height: 240)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Регионы")
                            .font(.headline)
                            .foregroundColor(.cyan)
                        ForEach(BiomeType.allCases, id: \.rawValue) { biome in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(viewModel.currentBiome == biome ? Color.yellow : Color.white.opacity(0.3))
                                    .frame(width: 8, height: 8)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(biome.displayName)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text(biome.subtitle)
                                        .font(.system(size: 11))
                                        .foregroundColor(.white.opacity(0.6))
                                }
                            }
                        }

                        Divider().background(Color.white.opacity(0.2))
                        HStack(spacing: 12) {
                            Label("Вы", systemImage: "circle.fill").foregroundColor(.yellow).font(.caption)
                            Label("Алтарь", systemImage: "sparkle").foregroundColor(.cyan).font(.caption)
                            Label("Босс", systemImage: "flame.fill").foregroundColor(.red).font(.caption)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(20)
            .frame(maxWidth: 560)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.08, green: 0.10, blue: 0.16)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.15), lineWidth: 1))
        }
    }
}

struct QuestLogModal: View {
    @ObservedObject var viewModel: GameViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()

            VStack(spacing: 12) {
                HStack {
                    Label("Журнал заданий", systemImage: "scroll.fill")
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundColor(.yellow)
                    Spacer()
                    Button {
                        viewModel.showQuestLog = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }

                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(QuestID.allCases) { q in
                            let done = viewModel.isCompleted(q)
                            let prog = viewModel.progress(for: q)
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: done ? "checkmark.circle.fill" : (q.isMain ? "star.circle.fill" : "circle.dashed"))
                                    .foregroundColor(done ? .green : (q.isMain ? .yellow : .cyan))
                                    .font(.title3)

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(q.title)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(.white)
                                        Text(q.isMain ? "СЮЖЕТ" : "ПОБОЧНОЕ")
                                            .font(.system(size: 9, weight: .bold))
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(q.isMain ? Color.yellow.opacity(0.25) : Color.cyan.opacity(0.25)))
                                            .foregroundColor(q.isMain ? .yellow : .cyan)
                                        Spacer()
                                        Text("\(prog)/\(q.targetCount)")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(done ? .green : .white)
                                    }

                                    Text(q.description)
                                        .font(.system(size: 12))
                                        .foregroundColor(.white.opacity(0.75))

                                    Text("Награда: \(q.rewardGold) золота, \(q.rewardXP) XP")
                                        .font(.system(size: 11))
                                        .foregroundColor(.yellow.opacity(0.85))
                                }
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(done ? 0.05 : 0.10)))
                        }
                    }
                }
                .frame(maxHeight: 240)
            }
            .padding(18)
            .frame(maxWidth: 540)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.08, green: 0.10, blue: 0.16)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.15), lineWidth: 1))
        }
    }
}

struct ShopModal: View {
    @ObservedObject var viewModel: GameViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()

            VStack(spacing: 12) {
                HStack {
                    Label("Кузница и Лавка", systemImage: "hammer.fill")
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundColor(.orange)
                    Spacer()
                    Text("Золото: \(viewModel.saveData.gold)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.yellow)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.yellow.opacity(0.18)))

                    Button {
                        viewModel.showShop = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }

                VStack(spacing: 8) {
                    shopRow(
                        title: "Улучшить Меч (Ур. \(viewModel.saveData.swordLevel))",
                        subtitle: "Текущий урон: \(viewModel.attackDamage) (+10 за ур.)",
                        cost: viewModel.swordUpgradeCost(),
                        icon: "bolt.horizontal.fill",
                        color: .cyan
                    ) { viewModel.upgradeSword() }

                    shopRow(
                        title: "Укрепить Броню (Ур. \(viewModel.saveData.armorLevel))",
                        subtitle: "Защита: -\(viewModel.damageReduction) урона, +20 Max HP",
                        cost: viewModel.armorUpgradeCost(),
                        icon: "shield.fill",
                        color: .orange
                    ) { viewModel.upgradeArmor() }

                    shopRow(
                        title: "Усилить Эфир (Ур. \(viewModel.saveData.magicLevel))",
                        subtitle: "Урон Вспышки: \(viewModel.novaDamage) (+16, +15 Маны)",
                        cost: viewModel.magicUpgradeCost(),
                        icon: "sparkles",
                        color: .purple
                    ) { viewModel.upgradeMagic() }

                    shopRow(
                        title: "Зелье Жизни (в сумке: \(viewModel.saveData.potions))",
                        subtitle: "Восстанавливает 50% здоровья в бою",
                        cost: viewModel.potionCost,
                        icon: "cross.vial.fill",
                        color: .green
                    ) { viewModel.buyPotion() }
                }
            }
            .padding(18)
            .frame(maxWidth: 520)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.08, green: 0.10, blue: 0.16)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.15), lineWidth: 1))
        }
    }

    private func shopRow(
        title: String,
        subtitle: String,
        cost: Int,
        icon: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
                .frame(width: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                Text(subtitle).font(.system(size: 11)).foregroundColor(.white.opacity(0.7))
            }
            Spacer()
            Button(action: action) {
                Text("\(cost) зол.")
                    .font(.system(size: 13, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 8).fill(viewModel.saveData.gold >= cost ? color : Color.gray.opacity(0.4)))
                    .foregroundColor(.black)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))
    }
}

struct DialogueOverlay: View {
    let dialogue: DialogueData
    let onClose: () -> Void
    let onOpenShop: (() -> Void)?

    @State private var lineIndex: Int = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack {
                Spacer()
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(dialogue.speaker)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.yellow)
                        Text("• \(dialogue.role)")
                            .font(.system(size: 12))
                            .foregroundColor(.cyan)
                        Spacer()
                    }

                    Text(dialogue.lines[min(lineIndex, dialogue.lines.count - 1)])
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack {
                        if let openShop = onOpenShop {
                            Button("Открыть лавку") {
                                onClose()
                                openShop()
                            }
                            .font(.system(size: 13, weight: .bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.green))
                            .foregroundColor(.black)
                        }
                        Spacer()
                        Button(lineIndex < dialogue.lines.count - 1 ? "Далее" : "Закрыть") {
                            if lineIndex < dialogue.lines.count - 1 {
                                lineIndex += 1
                            } else {
                                onClose()
                            }
                        }
                        .font(.system(size: 13, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.cyan))
                        .foregroundColor(.black)
                    }
                }
                .padding(16)
                .frame(maxWidth: 520)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.08, green: 0.10, blue: 0.17).opacity(0.96)))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cyan.opacity(0.5), lineWidth: 1.5))
                .padding(.bottom, 16)
            }
        }
    }
}
