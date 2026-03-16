//
//  MessageBubble.swift
//  三省六部 - 消息气泡组件
//  功能：聊天消息展示
//

import SwiftUI

struct MessageBubble: View {
    let message: ChatMessage
    let isCurrentUser: Bool
    
    var body: some View {
        HStack {
            if !isCurrentUser {
                // 对方头像
                AvatarView(avatarUrl: message.senderAvatar, name: message.senderName)
                    .frame(width: 40, height: 40)
            } else {
                Spacer()
            }
            
            // 消息内容
            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                // 发送者名字（仅显示对方的）
                if !isCurrentUser {
                    Text(message.senderName)
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                
                // 消息气泡
                Text(message.content)
                    .font(.body)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(isCurrentUser ? Color.blue : Color.gray.opacity(0.2))
                    )
                    .foregroundColor(isCurrentUser ? .white : .black)
                
                // 消息时间
                Text(formatTime(message.createdAt))
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity, alignment: isCurrentUser ? .trailing : .leading)
            
            if isCurrentUser {
                Spacer()
                    .frame(width: 40)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
    }
    
    private func formatTime(_ timeString: String) -> String {
        // 简化时间格式化
        return timeString
    }
}

// MARK: - 头像视图
struct AvatarView: View {
    let avatarUrl: String?
    let name: String
    
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.blue.opacity(0.2))
            
            if let url = URL(string: avatarUrl ?? "") {
                AsyncImage(url: url) { image in
                    image.resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Image(systemName: "person.circle.fill")
                        .foregroundColor(.blue)
                }
            } else {
                Image(systemName: "person.circle.fill")
                    .foregroundColor(.blue)
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        MessageBubble(
            message: ChatMessage(
                id: "1",
                roomId: "room1",
                senderId: "user1",
                senderName: "张三",
                senderAvatar: nil,
                content: "大家好，我是新加入的成员！",
                messageType: "text",
                createdAt: "2026-03-16T10:00:00Z"
            ),
            isCurrentUser: false
        )
        
        MessageBubble(
            message: ChatMessage(
                id: "2",
                roomId: "room1",
                senderId: "current",
                senderName: "我",
                senderAvatar: nil,
                content: "欢迎欢迎！",
                messageType: "text",
                createdAt: "2026-03-16T10:01:00Z"
            ),
            isCurrentUser: true
        )
    }
    .padding()
}
