//
//  ChatRoomView.swift
//  三省六部 - 聊天室界面
//  功能：显示消息列表、输入框、发送按钮
//

import SwiftUI

struct ChatRoomView: View {
    let room: ChatRoom
    @StateObject private var viewModel: ChatViewModel
    @State private var messageText = ""
    @State private var showingAlert = false
    
    @Environment(\.dismiss) private var dismiss
    
    init(room: ChatRoom, authViewModel: AuthViewModel?) {
        self.room = room
        _viewModel = StateObject(wrappedValue: ChatViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // 消息列表
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(viewModel.messages) { message in
                            MessageBubble(
                                message: message,
                                isCurrentUser: message.senderId == getCurrentUserId()
                            )
                            .id(message.id)
                        }
                    }
                    .padding(.vertical)
                }
                .onChange(of: viewModel.messages.count) { _, newValue in
                    if newValue > 0 {
                        scrollToBottom(proxy: proxy)
                    }
                }
            }
            
            Divider()
            
            // 输入框和发送按钮
            HStack(spacing: 12) {
                TextField("输入消息...", text: $messageText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .disabled(viewModel.isLoading)
                
                Button(action: sendMessage) {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 20))
                        .foregroundColor(messageText.isEmpty ? Color.gray : Color.blue)
                }
                .disabled(messageText.isEmpty || viewModel.isLoading)
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .navigationTitle(room.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadMessages()
        }
        .alert("提示", isPresented: $showingAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "发送失败")
        }
    }
    
    private func loadMessages() async {
        do {
            try await viewModel.fetchMessages(roomId: room.id)
        } catch {
            showingAlert = true
        }
    }
    
    private func sendMessage() {
        guard !messageText.isEmpty else { return }
        
        let content = messageText
        messageText = ""
        
        Task {
            await viewModel.sendMessage(content, to: room.id)
            
            if let error = viewModel.errorMessage {
                await MainActor.run {
                    showingAlert = true
                }
            }
        }
    }
    
    private func scrollToBottom(proxy: ScrollViewProxy) {
        if let lastMessage = viewModel.messages.last {
            withAnimation {
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }
    
    private func getCurrentUserId() -> String {
        // 从 UserDefaults 获取当前用户 ID
        if let userData = UserDefaults.standard.data(forKey: "user"),
           let user = try? JSONDecoder().decode(User.self, from: userData) {
            return user.id
        }
        return ""
    }
}

#Preview {
    NavigationView {
        ChatRoomView(
            room: ChatRoom(
                id: "room1",
                name: "三省六部交流群",
                avatarUrl: nil,
                memberCount: 50,
                lastMessage: "欢迎新成员",
                lastMessageTime: "2026-03-16T10:00:00Z",
                unreadCount: 3
            ),
            authViewModel: AuthViewModel()
        )
    }
}
