import SwiftUI

/// A stick figure in a 100 by 100 box. Each line is "x,y x,y ...".
struct Pose {
    let head: String
    let near: [String]
    var far: [String] = []
    var props: [String] = []
}

struct Guide {
    let words: [String]
    let poses: [Pose]
    let steps: [String]

    /// Matches on the exercise name, so renamed exercises keep their guide where possible.
    static func find(_ name: String) -> Guide? {
        let lower = name.lowercased()
        return all.first { guide in guide.words.contains { lower.contains($0) } }
    }

    static let all: [Guide] = [
        Guide(words: ["squat"], poses: [
            Pose(head: "47,14", near: ["46,25 46,52 46,71 46,90 54,91", "46,25 49,38 51,50"]),
            Pose(head: "55,35", near: ["50,46 37,71 57,73 47,90 55,91", "50,46 63,47 76,45"])
        ], steps: [
            "Stand with feet shoulder-width apart, toes slightly out.",
            "Push your hips back and bend your knees, as if sitting on a chair.",
            "Keep your heels down and your chest up.",
            "Push through your heels to stand."
        ]),
        Guide(words: ["lunge"], poses: [
            Pose(head: "47,14", near: ["46,25 46,52 46,71 46,90 54,91", "46,25 49,38 51,50"]),
            Pose(head: "48,29", near: ["47,41 47,69 66,71 66,90 74,91", "47,41 39,52 47,62"], far: ["47,69 39,86 20,87 20,92"])
        ], steps: [
            "Stand tall and take a long step forward.",
            "Lower until both knees are bent to about 90 degrees.",
            "Keep your front knee over your foot and your back straight.",
            "Push off the front foot to return, then change legs."
        ]),
        Guide(words: ["bridge"], poses: [
            Pose(head: "14,86", near: ["24,89 52,89 63,73 72,90 80,91", "24,89 37,92 50,92"]),
            Pose(head: "14,86", near: ["24,89 49,75 66,70 72,90 80,91", "24,89 37,92 50,92"])
        ], steps: [
            "Lie on your back with knees bent and feet flat.",
            "Squeeze your glutes and lift your hips.",
            "Stop when shoulders, hips and knees make a straight line.",
            "Lower slowly."
        ]),
        Guide(words: ["push"], poses: [
            Pose(head: "83,55", near: ["74,62 48,73 30,81 12,88 13,92", "74,62 76,76 75,91"]),
            Pose(head: "87,77", near: ["76,81 50,85 31,87 12,88 13,92", "76,81 63,75 73,91"])
        ], steps: [
            "Place your hands a little wider than your shoulders.",
            "Keep your body in one straight line from head to heels.",
            "Bend your elbows and lower your chest towards the floor.",
            "Push back up. Drop to your knees if it is too hard."
        ]),
        Guide(words: ["dip"], poses: [
            Pose(head: "49,28", near: ["47,40 51,66 69,70 75,90 83,91", "47,40 39,52 43,65"], props: ["18,34 18,92", "18,67 43,67", "41,67 41,92"]),
            Pose(head: "54,41", near: ["50,53 53,80 70,72 75,90 83,91", "50,53 35,53 43,65"], props: ["18,34 18,92", "18,67 43,67", "41,67 41,92"])
        ], steps: [
            "Put a steady chair against a wall and hold its front edge.",
            "Slide your hips just off the seat.",
            "Bend your elbows to lower your body a little, elbows pointing back.",
            "Push up again. Stop if your shoulders hurt."
        ]),
        Guide(words: ["plank"], poses: [
            Pose(head: "84,68", near: ["74,75 48,79 30,83 12,88 13,92", "74,75 74,91 88,91"])
        ], steps: [
            "Rest on your forearms, elbows under your shoulders.",
            "Lift your hips so your body makes one straight line.",
            "Tighten your stomach and keep breathing.",
            "Do not let your hips sag."
        ]),
        Guide(words: ["mountain climber"], poses: [
            Pose(head: "83,55", near: ["74,62 48,72 30,80 12,88 13,92", "74,62 76,76 75,91"], far: ["48,72 62,82 46,89 47,92"]),
            Pose(head: "83,55", near: ["74,62 48,72 62,82 46,89 47,92", "74,62 76,76 75,91"], far: ["48,72 30,80 12,88 13,92"])
        ], steps: [
            "Start at the top of a push-up.",
            "Bring one knee towards your chest.",
            "Swap legs in a steady rhythm.",
            "Keep your hips low and your hands under your shoulders."
        ]),
        Guide(words: ["stretch", "mobility"], poses: [
            Pose(head: "48,16", near: ["46,27 46,53 46,72 46,90 54,91", "46,27 38,16 42,4"]),
            Pose(head: "57,59", near: ["47,65 30,88 50,85 69,89 71,81", "47,65 56,75 67,81"])
        ], steps: [
            "Stand and reach up tall for 20 seconds.",
            "Sit with your legs out and reach towards your toes for 20 seconds.",
            "Roll your shoulders and turn gently from side to side.",
            "Stretch until you feel a mild pull, never pain."
        ]),
        Guide(words: ["walk", "jog"], poses: [
            Pose(head: "53,14", near: ["51,25 50,52 60,68 67,87 75,88", "51,25 42,36 45,48"], far: ["50,52 45,71 31,84 35,91", "51,25 58,37 69,32"]),
            Pose(head: "53,14", near: ["51,25 50,52 51,71 49,90 57,91", "51,25 51,38 59,47"], far: ["50,52 58,69 44,80 47,87"])
        ], steps: [
            "Stand tall and look ahead.",
            "Swing your arms and land on your heels.",
            "Walk fast enough to breathe harder but still talk.",
            "Slow down for the last 3 minutes."
        ])
    ]
}

struct PoseView: View {
    let pose: Pose

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 100
            func points(_ text: String) -> [CGPoint] {
                text.split(separator: " ").map { pair in
                    let xy = pair.split(separator: ",").map { Double($0) ?? 0 }
                    return CGPoint(x: xy[0] * scale, y: xy[1] * scale)
                }
            }
            func draw(_ lines: [String], _ color: Color, _ width: Double) {
                for line in lines {
                    var path = Path()
                    path.addLines(points(line))
                    context.stroke(path, with: .color(color),
                                   style: StrokeStyle(lineWidth: width * scale, lineCap: .round, lineJoin: .round))
                }
            }
            draw(["4,96 96,96"], .secondary.opacity(0.4), 1.5)
            draw(pose.props, .secondary, 3)
            draw(pose.far, Theme.accent.opacity(0.5), 5.5)
            draw(pose.near, Theme.accent, 5.5)
            if let head = points(pose.head).first {
                let r = 7 * scale
                context.fill(Path(ellipseIn: CGRect(x: head.x - r, y: head.y - r, width: 2 * r, height: 2 * r)),
                             with: .color(Theme.accent))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 170)
        .accessibilityHidden(true)
    }
}

/// Folds open under an exercise. Shows nothing for exercises without a guide.
struct GuideView: View {
    let name: String

    var body: some View {
        if let guide = Guide.find(name) {
            DisclosureGroup("How to do it") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        ForEach(guide.poses.indices, id: \.self) { PoseView(pose: guide.poses[$0]) }
                    }
                    ForEach(guide.steps.indices, id: \.self) { i in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(i + 1).").monospacedDigit().foregroundStyle(.secondary)
                            Text(guide.steps[i])
                        }
                        .font(.subheadline)
                    }
                }
                .padding(.vertical, 6)
            }
        }
    }
}
