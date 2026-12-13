import SwiftUI
import SpriteKit

struct GameView: View {
    @ObservedObject var viewModel: GameViewModel
    let scene: GameScene

    var body: some View {
        ZStack {
            SpriteView(scene: scene, preferredFramesPerSecond: 60)
                .ignoresSafeArea()

            if !viewModel.isInMainMenu {
                hudLayer
            }

            if viewModel.isInMainMenu {
                MainMenuOverlay(viewModel: viewModel)
            }

            if viewModel.showWorldMap {
                WorldMapModal(viewModel: viewModel)
            }

            if viewModel.showQuestLog {
                QuestLogModal(viewModel: viewModel)
            }

            if viewModel.showShop {
                ShopModal(viewModel: viewModel)
            }

            if let dialogue = viewModel.activeDialogue {
                DialogueOverlay(
                    dialogue: dialogue,
                    onClose: { viewModel.activeDialogue = nil },
                    onOpenShop: dialogue.npcKind == .alchemist ? { viewModel.showShop = true } : nil
                )
            }

            if viewModel.isPaused {
                pauseOverlay
            }

            if viewModel.isGameOver {
                gameOverOverlay
            }

            if viewModel.isVictory {
                victoryOverlay
            }
        }
    }

    // MARK: - HUD
    private var hudLayer: some View {
        VStack {
            // Top bar
            HStack(alignment: .top, spacing: 12) {
                // Player stats (HP, Mana, XP, Gold)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text("Ур. \(viewModel.saveData.level)")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(.black)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.yellow))

                        Text(viewModel.currentBiome.displayName)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .shadow(radius: 2)
                    }

                    statBar(
                        current: viewModel.saveData.hp,
                        maxVal: viewModel.saveData.maxHP,
                        color: .red,
                        label: "HP"
                    )
                    statBar(
                        current: viewModel.saveData.mana,
                        maxVal: viewModel.saveData.maxMana,
                        color: .cyan,
                        label: "MP"
                    )

                    HStack(spacing: 10) {
                        Label("\(viewModel.saveData.gold)", systemImage: "dollarsign.circle.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.yellow)
                        Label("\(viewModel.saveData.shardsCollected)/3", systemImage: "diamond.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.cyan)
                    }
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.55)))

                Spacer()

                // Center Boss Bar or Toast
                VStack(spacing: 6) {
                    if let bhp = viewModel.bossHP, let bmax = viewModel.bossMaxHP, bmax > 0 {
                        VStack(spacing: 3) {
                            Text("МАЛАКОР, ПЕПЕЛЬНЫЙ СТРАЖ")
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(.orange)
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.black.opacity(0.7))
                                    Capsule()
                                        .fill(LinearGradient(colors: [.red, .orange], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: g.size.width * max(0, CGFloat(bhp) / CGFloat(bmax)))
                                }
                            }
                            .frame(width: 220, height: 10)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.65)))
                    }

                    if let toast = viewModel.toastMessage {
                        Text(toast)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.black.opacity(0.78)))
                            .overlay(Capsule().stroke(Color.cyan.opacity(0.5), lineWidth: 1))
                            .transition(.opacity)
                    }
                }

                Spacer()

                // Top Right: Active Quest + Minimap + Buttons
                HStack(alignment: .top, spacing: 8) {
                    if let q = viewModel.primaryActiveQuest {
                        Button {
                            viewModel.showQuestLog = true
                        } label: {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(q.title)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.yellow)
                                Text("\(viewModel.progress(for: q))/\(q.targetCount)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.85))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.55)))
                        }
                    }

                    // Minimap button
                    Button {
                        viewModel.showWorldMap = true
                    } label: {
                        ZStack(alignment: .topLeading) {
                            if let img = viewModel.minimapImage {
                                Image(uiImage: img)
                                    .resizable()
                                    .interpolation(.none)
                                    .frame(width: 72, height: 72)
                                    .cornerRadius(10)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cyan.opacity(0.7), lineWidth: 1.5))

                                let px = CGFloat(viewModel.saveData.playerGridX) / CGFloat(WorldMapData.mapSize) * 72
                                let py = (1.0 - CGFloat(viewModel.saveData.playerGridY) / CGFloat(WorldMapData.mapSize)) * 72
                                Circle()
                                    .fill(Color.yellow)
                                    .frame(width: 6, height: 6)
                                    .position(x: px, y: py)
                            }
                        }
                    }

                    VStack(spacing: 6) {
                        Button {
                            viewModel.isPaused = true
                        } label: {
                            Image(systemName: "pause.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(Color.black.opacity(0.6)))
                        }

                        Button {
                            viewModel.showQuestLog = true
                        } label: {
                            Image(systemName: "scroll.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.yellow)
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(Color.black.opacity(0.6)))
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)

            Spacer()

            // Bottom Controls
            HStack(alignment: .bottom) {
                VirtualJoystick { vec in
                    viewModel.joystickVector = vec
                }
                .padding(.leading, 18)
                .padding(.bottom, 14)

                Spacer()

                // Context Interact Button
                if let prompt = viewModel.nearbyPrompt {
                    Button {
                        viewModel.triggerInteract()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: prompt.icon)
                                .font(.system(size: 16, weight: .bold))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(prompt.title)
                                    .font(.system(size: 12, weight: .bold))
                                Text(prompt.subtitle)
                                    .font(.system(size: 10))
                                    .opacity(0.85)
                            }
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Color.yellow))
                        .shadow(color: .yellow.opacity(0.5), radius: 8)
                    }
                    .padding(.bottom, 22)
                }

                Spacer()

                // Right Action Cluster
                HStack(alignment: .bottom, spacing: 12) {
                    VStack(spacing: 10) {
                        ActionCircleButton(
                            icon: "cross.vial.fill",
                            label: "Зелье",
                            color: .green,
                            size: 50,
                            badgeCount: viewModel.saveData.potions
                        ) {
                            viewModel.triggerPotion()
                        }

                        ActionCircleButton(
                            icon: "wind",
                            label: "Рывок",
                            color: .teal,
                            size: 54,
                            cooldownRatio: viewModel.dashCooldownRatio
                        ) {
                            viewModel.triggerDash()
                        }
                    }

                    VStack(spacing: 10) {
                        ActionCircleButton(
                            icon: "sparkles",
                            label: "Эфир",
                            color: .purple,
                            size: 56,
                            cooldownRatio: viewModel.novaCooldownRatio
                        ) {
                            viewModel.triggerNova()
                        }

                        ActionCircleButton(
                            icon: "bolt.horizontal.fill",
                            label: "Атака",
                            color: .cyan,
                            size: 72
                        ) {
                            viewModel.triggerAttack()
                        }
                    }
                }
                .padding(.trailing, 18)
                .padding(.bottom, 14)
            }
        }
    }

    private func statBar(current: Int, maxVal: Int, color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.8))
                .frame(width: 20, alignment: .leading)

            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.18))
                Capsule()
                    .fill(color)
                    .frame(width: 110 * max(0, min(1, CGFloat(current) / CGFloat(max(1, maxVal)))))
            }
            .frame(width: 110, height: 8)

            Text("\(current)/\(maxVal)")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white.opacity(0.9))
        }
    }

    // MARK: - Overlays
    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("ПАУЗА")
                    .font(.system(size: 26, weight: .black, design: .serif))
                    .foregroundColor(.white)

                Button("Продолжить") { viewModel.isPaused = false }
                    .buttonStyle(.borderedProminent)
                    .tint(.cyan)

                Button(viewModel.saveData.soundEnabled ? "Звук: ВКЛ" : "Звук: ВЫКЛ") {
                    viewModel.toggleSound()
                }
                .buttonStyle(.bordered)
                .tint(.white)

                Button("В главное меню") {
                    viewModel.persist()
                    viewModel.isPaused = false
                    viewModel.isInMainMenu = true
                }
                .buttonStyle(.bordered)
                .tint(.red)
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.08, green: 0.10, blue: 0.16)))
        }
    }

    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("ВЫ ПАЛИ В БОЮ")
                    .font(.system(size: 28, weight: .black, design: .serif))
                    .foregroundColor(.red)
                Text("Прогресс и экипировка сохранены. Вы возродитесь у Фонтана Жизни.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Button("Возродиться в Оукхейвене") {
                    viewModel.respawnAtVillage()
                }
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.cyan))
                .foregroundColor(.black)
            }
            .padding(24)
            .frame(maxWidth: 420)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.10, green: 0.08, blue: 0.12)))
        }
    }

    private var victoryOverlay: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("ПОБЕДА!")
                    .font(.system(size: 32, weight: .black, design: .serif))
                    .foregroundColor(.yellow)
                Text("Малакор повержен! Свет Эфира вновь сияет над Элдорией.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.88))
                    .multilineTextAlignment(.center)
                Button("Продолжить исследование мира") {
                    viewModel.isVictory = false
                }
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.yellow))
                .foregroundColor(.black)
            }
            .padding(24)
            .frame(maxWidth: 440)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.08, green: 0.12, blue: 0.18)))
        }
    }
}
