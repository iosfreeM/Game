import SwiftUI

struct VirtualJoystick: View {
    var onChange: (CGVector) -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var isActive: Bool = false

    private let outerRadius: CGFloat = 56
    private let knobRadius: CGFloat = 24

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(isActive ? 0.42 : 0.28))
                .frame(width: outerRadius * 2, height: outerRadius * 2)
                .overlay(
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color.cyan.opacity(0.65), Color.white.opacity(0.2)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                )

            // Directional subtle crosshairs
            Image(systemName: "plus")
                .font(.system(size: 16, weight: .ultraLight))
                .foregroundColor(.white.opacity(0.2))

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.cyan.opacity(0.95), Color.blue.opacity(0.75)],
                        center: .center,
                        startRadius: 2,
                        endRadius: knobRadius
                    )
                )
                .frame(width: knobRadius * 2, height: knobRadius * 2)
                .shadow(color: .cyan.opacity(0.5), radius: isActive ? 8 : 3)
                .offset(dragOffset)
        }
        .contentShape(Circle().size(width: 150, height: 150))
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    isActive = true
                    let dx = value.translation.width
                    let dy = value.translation.height
                    let dist = hypot(dx, dy)
                    let maxDist = outerRadius - 10
                    if dist > maxDist && dist > 0 {
                        let scale = maxDist / dist
                        dragOffset = CGSize(width: dx * scale, height: dy * scale)
                    } else {
                        dragOffset = value.translation
                    }
                    // Note: SwiftUI Y is down, SpriteKit Y is up
                    let normX = dragOffset.width / maxDist
                    let normY = -dragOffset.height / maxDist
                    onChange(CGVector(dx: normX, dy: normY))
                }
                .onEnded { _ in
                    isActive = false
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
                        dragOffset = .zero
                    }
                    onChange(.zero)
                }
        )
    }
}

struct ActionCircleButton: View {
    let icon: String
    let label: String
    let color: Color
    let size: CGFloat
    var cooldownRatio: CGFloat = 0
    var badgeCount: Int? = nil
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [color.opacity(0.75), color.opacity(0.32)],
                            center: .center,
                            startRadius: 4,
                            endRadius: size * 0.5
                        )
                    )
                    .frame(width: size, height: size)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.45), lineWidth: 1.5)
                    )

                if cooldownRatio > 0.01 {
                    Circle()
                        .trim(from: 0, to: cooldownRatio)
                        .stroke(Color.black.opacity(0.68), lineWidth: size * 0.45)
                        .frame(width: size * 0.55, height: size * 0.55)
                        .rotationEffect(.degrees(-90))
                }

                VStack(spacing: 1) {
                    Image(systemName: icon)
                        .font(.system(size: size * 0.36, weight: .bold))
                        .foregroundColor(.white)
                    Text(label)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                }

                if let count = badgeCount {
                    Text("\(count)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.black.opacity(0.8)))
                        .offset(x: size * 0.34, y: -size * 0.34)
                }
            }
            .scaleEffect(isPressed ? 0.90 : 1.0)
            .shadow(color: color.opacity(0.45), radius: 6)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}
