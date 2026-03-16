//
//  ChatViewModel.swift
//  三省六部 - 群聊逻辑
//  功能：群聊列表、消息收发、腾讯云 IM 集成
//

import Foundation
import Combine

class ChatViewModel: ObservableObject {
    @Published var chatRooms: [ChatRoom] = []
    @Published var currentRoom: ChatRoom?
    @Published var messages: [ChatMessage] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let apiService = ChatAPIService()
    private var authViewModel: AuthViewModel?
    private var cancellables = Set<AnyCancellable>()
    
    init(authViewModel: AuthViewModel? = nil) {
        self.authViewModel = authViewModel
    }
    
    // 获取群聊列表
    func fetchChatRooms() async {
        isLoading = true
        errorMessage = nil
        
        do {
            guard let token = authViewModel?.getToken() else {
                throw ChatError.notLoggedIn
            }
            
            chatRooms = try await apiService.getChatRooms(token: token)
            
        } catch {
            errorMessage = "获取群聊列表失败：\(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // 加入群聊
    func joinChatRoom(roomId: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            guard let token = authViewModel?.getToken() else {
                throw ChatError.notLoggedIn
            }
            
            currentRoom = try await apiService.joinChatRoom(roomId: roomId, token: token)
            try await fetchMessages(roomId: roomId)
            
        } catch {
            errorMessage = "加入群聊失败：\(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // 获取消息列表
    func fetchMessages(roomId: String) async throws {
        do {
            guard let token = authViewModel?.getToken() else {
                throw ChatError.notLoggedIn
            }
            
            messages = try await apiService.getMessages(roomId: roomId, token: token)
            
        } catch {
            throw error
        }
    }
    
    // 发送消息
    func sendMessage(_ content: String, to roomId: String) async {
        guard !content.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        
        do {
            guard let token = authViewModel?.getToken() else {
                throw ChatError.notLoggedIn
            }
            
            // 先获取 UserSig（腾讯云 IM）
            let userSig = try await apiService.getUserSig(token: token)
            
            // 发送消息
            let newMessage = try await apiService.sendMessage(
                roomId: roomId,
                content: content,
                token: token,
                userSig: userSig
            )
            
            await MainActor.run {
                self.messages.append(newMessage)
            }
            
        } catch {
            await MainActor.run {
                self.errorMessage = "发送消息失败：\(error.localizedDescription)"
            }
        }
    }
    
    // 获取腾讯云 UserSig
    func getUserSig() async throws -> String {
        guard let token = authViewModel?.getToken() else {
            throw ChatError.notLoggedIn
        }
        return try await apiService.getUserSig(token: token)
    }
}

// MARK: - 数据模型
struct ChatRoom: Codable, Identifiable {
    let id: String
    let name: String
    let avatarUrl: String?
    let memberCount: Int
    let lastMessage: String?
    let lastMessageTime: String?
    let unreadCount: Int
}

struct ChatMessage: Codable, Identifiable {
    let id: String
    let roomId: String
    let senderId: String
    let senderName: String
    let senderAvatar: String?
    let content: String
    let messageType: String
    let createdAt: String
}

enum ChatError: Error {
    case notLoggedIn
    case invalidURL
    case networkError
    case imSdkError
}

// MARK: - 聊天 API 服务
class ChatAPIService {
    let baseURL = "http://localhost:3000/api"
    
    // 获取群聊列表
    func getChatRooms(token: String) async throws -> [ChatRoom] {
        guard let url = URL(string: "\(baseURL)/chat/rooms") else {
            throw ChatError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode([ChatRoom].self, from: data)
    }
    
    // 加入群聊
    func joinChatRoom(roomId: String, token: String) async throws -> ChatRoom {
        guard let url = URL(string: "\(baseURL)/chat/rooms/\(roomId)/join") else {
            throw ChatError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(ChatRoom.self, from: data)
    }
    
    // 获取消息列表
    func getMessages(roomId: String, token: String) async throws -> [ChatMessage] {
        guard let url = URL(string: "\(baseURL)/chat/rooms/\(roomId)/messages") else {
            throw ChatError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode([ChatMessage].self, from: data)
    }
    
    // 发送消息
    func sendMessage(roomId: String, content: String, token: String, userSig: String) async throws -> ChatMessage {
        guard let url = URL(string: "\(baseURL)/chat/rooms/\(roomId)/messages") else {
            throw ChatError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: String] = [
            "content": content,
            "message_type": "text",
            "user_sig": userSig
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(ChatMessage.self, from: data)
    }
    
    // 获取腾讯云 UserSig
    func getUserSig(token: String) async throws -> String {
        guard let url = URL(string: "\(baseURL)/chat/getsig") else {
            throw ChatError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let userSig = json["user_sig"] as? String {
            return userSig
        }
        
        throw ChatError.imSdkError
    }
}
