//
//  SanshengApp.swift
//  三省六部 - iOS 原生应用
//  功能：活动发起/加入、群聊、照片归档
//

import SwiftUI

@main
struct SanshengApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some Scene {
        WindowGroup {
            Group {
                if authViewModel.isLoggedIn {
                    MainTabView()
                        .environmentObject(appState)
                        .environmentObject(authViewModel)
                } else {
                    LoginView()
                        .environmentObject(authViewModel)
                }
            }
            .environmentObject(appState)
        }
    }
}

// MARK: - 主标签视图
struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authViewModel: AuthViewModel
    
    var body: some View {
        TabView {
            ContentView()
                .tabItem {
                    Label("活动", systemImage: "calendar")
                }
            
            ChatView(authViewModel: authViewModel)
                .tabItem {
                    Label("群聊", systemImage: "bubble.left.and.bubble.right")
                }
            
            FriendsView()
                .tabItem {
                    Label("好友", systemImage: "person.2")
                }
            
            DiscoverView()
                .tabItem {
                    Label("发现", systemImage: "compass")
                }
        }
    }
}

// MARK: - 应用状态管理
class AppState: ObservableObject {
    @Published var currentUser: User?
    @Published var activities: [Activity] = []
    @Published var currentActivity: Activity?
    
    let apiService = APIService()
    
    init() {
        // 尝试加载本地用户信息
        loadUser()
    }
    
    func loadUser() {
        if let data = UserDefaults.standard.data(forKey: "user"),
           let user = try? JSONDecoder().decode(User.self, from: data) {
            currentUser = user
        }
    }
    
    func saveUser(_ user: User) {
        currentUser = user
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: "user")
        }
    }
    
    func fetchActivities() async {
        do {
            activities = try await apiService.getActivities()
        } catch {
            print("Failed to fetch activities: \(error)")
        }
    }
    
    func createActivity(title: String, description: String, location: String?, startTime: Date?, endTime: Date?) async throws -> Activity {
        guard let user = currentUser else { throw AppError.notLoggedIn }
        return try await apiService.createActivity(
            title: title,
            description: description,
            creatorId: user.id,
            location: location,
            startTime: startTime,
            endTime: endTime
        )
    }
    
    func joinActivity(_ activityId: String) async throws {
        guard let user = currentUser else { throw AppError.notLoggedIn }
        try await apiService.joinActivity(activityId, userId: user.id)
    }
}

// MARK: - 数据模型
struct User: Codable, Identifiable {
    let id: String
    let username: String
    let avatarUrl: String?
}

struct Activity: Codable, Identifiable {
    let id: String
    let title: String
    let description: String?
    let creatorId: String
    let createdAt: String
    let location: String?
    let startTime: String?
    let endTime: String?
    let status: String
    
    var members: [User] = []
    var messages: [Message] = []
    var photos: [Photo] = []
}

struct Message: Codable, Identifiable {
    let id: String
    let activityId: String
    let userId: String
    let content: String
    let messageType: String
    let createdAt: String
    var username: String?
    var avatarUrl: String?
}

struct Photo: Codable, Identifiable {
    let id: String
    let activityId: String
    let userId: String
    let filePath: String
    let thumbnailPath: String?
    let caption: String?
    let uploadedAt: String
    var username: String?
    var avatarUrl: String?
}

enum AppError: Error {
    case notLoggedIn
    case networkError
    case invalidResponse
}

// MARK: - API 服务
class APIService {
    let baseURL = "http://localhost:3000/api"
    
    func getActivities() async throws -> [Activity] {
        guard let url = URL(string: "\(baseURL)/activities") else { throw AppError.networkError }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([Activity].self, from: data)
    }
    
    func getActivity(_ id: String) async throws -> Activity {
        guard let url = URL(string: "\(baseURL)/activities/\(id)") else { throw AppError.networkError }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(Activity.self, from: data)
    }
    
    func createActivity(title: String, description: String, creatorId: String, location: String?, startTime: Date?, endTime: Date?) async throws -> Activity {
        guard let url = URL(string: "\(baseURL)/activities") else { throw AppError.networkError }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "title": title,
            "description": description,
            "creator_id": creatorId,
            "location": location ?? "",
            "start_time": startTime?.iso8601 ?? "",
            "end_time": endTime?.iso8601 ?? ""
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(Activity.self, from: data)
    }
    
    func joinActivity(_ activityId: String, userId: String) async throws {
        guard let url = URL(string: "\(baseURL)/activities/\(activityId)/join") else { throw AppError.networkError }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: String] = ["user_id": userId]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        _ = try await URLSession.shared.data(for: request)
    }
    
    func getMessages(_ activityId: String) async throws -> [Message] {
        guard let url = URL(string: "\(baseURL)/activities/\(activityId)/messages") else { throw AppError.networkError }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([Message].self, from: data)
    }
    
    func sendMessage(_ activityId: String, userId: String, content: String, messageType: String = "text") async throws {
        guard let url = URL(string: "\(baseURL)/activities/\(activityId)/messages") else { throw AppError.networkError }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: String] = [
            "user_id": userId,
            "content": content,
            "message_type": messageType
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        _ = try await URLSession.shared.data(for: request)
    }
    
    func uploadPhoto(_ activityId: String, userId: String, imageData: Data, caption: String?) async throws -> Photo {
        guard let url = URL(string: "\(baseURL)/activities/\(activityId)/photos") else { throw AppError.networkError }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        
        // user_id
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"user_id\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(userId)\r\n".data(using: .utf8)!)
        
        // caption
        if let caption = caption {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"caption\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(caption)\r\n".data(using: .utf8)!)
        }
        
        // photo file
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"photo\"; filename=\"photo.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(Photo.self, from: data)
    }
}

extension Date {
    var iso8601: String {
        ISO8601DateFormatter().string(from: self)
    }
}
