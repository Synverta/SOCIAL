//
//  ChatView.swift
//  三省六部 - 群聊列表界面
//  功能：显示用户加入的所有群聊
//

import SwiftUI

struct ChatView: View {
    @StateObject private var viewModel: ChatViewModel
    private let authViewModel: AuthViewModel?
    @State private var selectedRoom: ChatRoom?
    @State private var showingChatRoom = false
    
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
        _viewModel = StateObject(wrappedValue: ChatViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading && viewModel.chatRooms.isEmpty {
                    ProgressView("加载中...")
                } else if viewModel.chatRooms.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        
                        Text("暂无群聊")
                            .font(.title2)
                            .foregroundColor(.gray)
                        
                        Text("加入群聊后，这里会显示群聊列表")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                } else {
                    List(viewModel.chatRooms) { room in
                        ChatRoomRow(room: room)
                            .onTapGesture {
                                selectedRoom = room
                                showingChatRoom = true
                            }
                    }
                    .refreshable {
                        await viewModel.fetchChatRooms()
                    }
                }
            }
            .navigationTitle("群聊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await viewModel.fetchChatRooms()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .task {
                await viewModel.fetchChatRooms()
            }
            .background(
                NavigationLink(isActive: $showingChatRoom) {
                    if let room = selectedRoom {
                        ChatRoomView(room: room, authViewModel: authViewModel)
                    }
                } label: {
                    EmptyView()
                }
                .hidden()
            )
        }
    }
}

// MARK: - 群聊列表行
struct ChatRoomRow: View {
    let room: ChatRoom
    
    var body: some View {
        HStack(spacing: 12) {
            // 群聊头像
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                
                if let avatarUrl = room.avatarUrl,
                   let url = URL(string: avatarUrl) {
                    AsyncImage(url: url) { image in
                        image.resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Image(systemName: "person.2")
                            .foregroundColor(.blue)
                    }
                } else {
                    Image(systemName: "person.2")
                        .foregroundColor(.blue)
                }
            }
            .frame(width: 50, height: 50)
            
            // 群聊信息
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(room.name)
                        .font(.headline)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if let lastTime = room.lastMessageTime {
                        Text(formatTime(lastTime))
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
                
                if let lastMessage = room.lastMessage {
                    Text(lastMessage)
                        .font(.caption)
                        .foregroundColor(.gray)
                        .lineLimit(1)
                }
            }
            
            // 未读消息数
            if room.unreadCount > 0 {
                Text("\(room.unreadCount)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.red)
                    .clipShape(Capsule())
            }
        }
        .padding(.vertical, 4)
    }
    
    private func formatTime(_ timeString: String) -> String {
        // 简化时间格式化
        return timeString
    }
}

#Preview {
    ChatView(authViewModel: AuthViewModel())
}
