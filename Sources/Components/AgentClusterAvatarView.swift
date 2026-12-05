import SwiftUI

struct AgentClusterAvatarView: View {
    let avatars: [AvatarSpec]
    var size: CGFloat = 52

    var body: some View {
        let items = Array(avatars.prefix(4))
        let itemSize = size * 0.56

        ZStack {
            if items.count >= 4 {
                ProceduralAvatarView(spec: items[0], size: itemSize)
                    .offset(x: -size * 0.21, y: -size * 0.20)
                ProceduralAvatarView(spec: items[1], size: itemSize * 0.96)
                    .offset(x: size * 0.20, y: -size * 0.14)
                ProceduralAvatarView(spec: items[2], size: itemSize * 0.96)
                    .offset(x: -size * 0.20, y: size * 0.20)
                ProceduralAvatarView(spec: items[3], size: itemSize)
                    .offset(x: size * 0.21, y: size * 0.21)
            } else if items.count == 3 {
                ProceduralAvatarView(spec: items[0], size: itemSize)
                    .offset(x: 0, y: -size * 0.21)
                ProceduralAvatarView(spec: items[1], size: itemSize)
                    .offset(x: -size * 0.22, y: size * 0.18)
                ProceduralAvatarView(spec: items[2], size: itemSize)
                    .offset(x: size * 0.22, y: size * 0.18)
            } else if let first = items.first {
                ProceduralAvatarView(spec: first, size: size)
            }
        }
        .frame(width: size, height: size)
    }
}

struct AgentAvatarBadge: View {
    let agent: Agent
    var size: CGFloat = 52

    var body: some View {
        if let group = agent.groupAvatars, !group.isEmpty {
            AgentClusterAvatarView(avatars: group, size: size)
        } else {
            ProceduralAvatarView(spec: agent.avatar, size: size)
        }
    }
}
