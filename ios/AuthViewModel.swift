//
//  AuthViewModel.swift
//  三省六部 - 认证逻辑
//  功能：用户登录/注册，JWT Token 管理
//

import Foundation
import Combine

class AuthViewModel: ObservableObject {
    @Published var isLoggedIn = false
    @Published var currentUser: User?
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    private let apiService = AuthAPIService()
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        checkLoginStatus()
    }
    
    // 检查登录状态
    func checkLoginStatus() {
        if let token = UserDefaults.standard.string(forKey: "jwt_token"),
           !token.isEmpty,
           let userData = UserDefaults.standard.data(forKey: "user"),
           let user = try? JSONDecoder().decode(User.self, from: userData) {
            self.currentUser = user
            self.isLoggedIn = true
        }
    }
    
    // 登录
    func login(username: String, password: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await apiService.login(username: username, password: password)
            
            // 保存 JWT token
            UserDefaults.standard.set(response.token, forKey: "jwt_token")
            
            // 保存用户信息
            if let userData = try? JSONEncoder().encode(response.user) {
                UserDefaults.standard.set(userData, forKey: "user")
            }
            
            self.currentUser = response.user
            self.isLoggedIn = true
            
        } catch {
            self.errorMessage = "登录失败：\(error.localizedDescription)"
            self.isLoggedIn = false
        }
        
        isLoading = false
    }
    
    // 注册
    func register(username: String, password: String, confirmPassword: String) async {
        isLoading = true
        errorMessage = nil
        
        // 验证密码
        if password != confirmPassword {
            self.errorMessage = "两次输入的密码不一致"
            self.isLoading = false
            return
        }
        
        if password.count < 6 {
            self.errorMessage = "密码长度不能少于 6 位"
            self.isLoading = false
            return
        }
        
        do {
            let response = try await apiService.register(username: username, password: password)
            
            // 保存 JWT token
            UserDefaults.standard.set(response.token, forKey: "jwt_token")
            
            // 保存用户信息
            if let userData = try? JSONEncoder().encode(response.user) {
                UserDefaults.standard.set(userData, forKey: "user")
            }
            
            self.currentUser = response.user
            self.isLoggedIn = true
            
        } catch {
            self.errorMessage = "注册失败：\(error.localizedDescription)"
            self.isLoggedIn = false
        }
        
        isLoading = false
    }
    
    // 登出
    func logout() {
        UserDefaults.standard.removeObject(forKey: "jwt_token")
        UserDefaults.standard.removeObject(forKey: "user")
        self.currentUser = nil
        self.isLoggedIn = false
        self.errorMessage = nil
    }
    
    // 获取 JWT token
    func getToken() -> String? {
        return UserDefaults.standard.string(forKey: "jwt_token")
    }
}

// MARK: - 认证 API 服务
class AuthAPIService {
    let baseURL = "http://localhost:3000/api"
    
    struct LoginResponse: Codable {
        let token: String
        let user: User
    }
    
    func login(username: String, password: String) async throws -> LoginResponse {
        guard let url = URL(string: "\(baseURL)/auth/login") else {
            throw AuthError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: String] = [
            "username": username,
            "password": password
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw AuthError.loginFailed
        }
        
        return try JSONDecoder().decode(LoginResponse.self, from: data)
    }
    
    func register(username: String, password: String) async throws -> LoginResponse {
        guard let url = URL(string: "\(baseURL)/auth/register") else {
            throw AuthError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: String] = [
            "username": username,
            "password": password
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 201 || httpResponse.statusCode == 200 else {
            throw AuthError.registerFailed
        }
        
        return try JSONDecoder().decode(LoginResponse.self, from: data)
    }
}

enum AuthError: Error {
    case invalidURL
    case loginFailed
    case registerFailed
    case networkError
}
