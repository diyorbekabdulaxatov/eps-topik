import EPSCore
import SwiftUI

/// Daraja va XP kartasi.
struct LevelCard: View {
    let xp: Int

    var body: some View {
        let level = PlayerLevel.forXP(xp)
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Color(.systemGray5), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: level.progress)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(level.level)")
                    .font(.title2.bold())
                    .monospacedDigit()
            }
            .frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 4) {
                Text(level.titleUz).font(.headline)
                Text("\(xp) XP").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                if let next = level.nextLevelXP {
                    Text("Keyingi darajagacha \(next - xp) XP")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Eng yuqori daraja!").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}

/// Kunlik maqsad halqasi (XP).
struct DailyGoalRing: View {
    let xp: Int
    let goal: Int

    var body: some View {
        let progress = goal > 0 ? min(Double(xp) / Double(goal), 1) : 0
        ZStack {
            Circle().stroke(Color(.systemGray5), lineWidth: 7)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(progress >= 1 ? Theme.correct : Color.orange, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.snappy, value: progress)
            if progress >= 1 {
                Image(systemName: "checkmark").font(.headline.bold()).foregroundStyle(Theme.correct)
            } else {
                Text("\(xp)").font(.caption.bold()).monospacedDigit()
            }
        }
        .frame(width: 48, height: 48)
        .accessibilityLabel(Text("Kunlik maqsad: \(xp) / \(goal) XP"))
    }
}

struct AchievementsGrid: View {
    let unlocked: Set<String>

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 12)], spacing: 16) {
            ForEach(Achievements.all.map(\.0)) { achievement in
                let isUnlocked = unlocked.contains(achievement.id)
                VStack(spacing: 6) {
                    Image(systemName: achievement.symbol)
                        .font(.title2)
                        .foregroundStyle(isUnlocked ? Color.white : Color.secondary)
                        .frame(width: 52, height: 52)
                        .background(isUnlocked ? AnyShapeStyle(Color.orange.gradient) : AnyShapeStyle(Color(.systemGray5)), in: Circle())
                    Text(achievement.titleUz)
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                    Text(achievement.detailUz)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .opacity(isUnlocked ? 1 : 0.6)
                .accessibilityElement(children: .combine)
                .accessibilityValue(isUnlocked ? "Olingan" : "Hali olinmagan")
            }
        }
    }
}
