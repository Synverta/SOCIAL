//
//  FriendsView.swift
//  三省六部 - 好友页面
//

import SwiftUI

struct FriendsView: View {
    @EnvironmentObject var appState: AppState
    @State private var friends: [Friend] = []
    @State private var pendingRequests: [FriendRequest] = []
    @State private var showingAddFriend = false
    @State private var searchQuery = ""
    
    var body: some View {
        NavigationView {
            List {
                // 好友请求
                if !pendingRequests.isEmpty {
                    Section(header: Text("好友请求 (\(pendingRequests.count))")) {
                        ForEach(pendingRequests) { request in
                            FriendRequestRow(request: request, onAccept: acceptRequest, onReject: rejectRequest)
                        }
                    }
                }
                
                // 好友列表
                Section(header: Text("我的好友 (\(friends.count))")) {
                    ForEach(friends) { friend in
                        FriendRow(friend: friend)
                    }
                }
            }
            .navigationTitle("好友")
            .searchable(text: $searchQuery, prompt: "搜索好友")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddFriend = true }) {
                        Image(systemName: "person.badge.plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddFriend) {
                AddFriendView()
            }
            .task {
                await loadData()
            }
        }
    }
    
    func loadData() async {
        // 加载好友列表和请求
        print("Loading friends and requests...")
    }
    
    func acceptRequest(_ requestId: String) {
        // 接受好友请求
        print("Accepting request: \(requestId)")
    }
    
    func rejectRequest(_ requestId: String) {
        // 拒绝好友请求
        print("Rejecting request: \(requestId)")
    }
}

// MARK: - 好友请求行
struct FriendRequestRow: View {
    let request: FriendRequest
    let onAccept: (String) -> Void
    let onReject: (String) -> Void
    
    var body: some View {
        HStack {
            AsyncImage(url: URL(string: request.avatarUrl ?? "")) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle().fill(Color.gray.opacity(0.3))
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(request.username)
                    .font(.headline)
                if let message = request.message {
                    Text(message)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                Button(action: { onAccept(request.id) }) {
                    Image(systemName: "checkmark")
                        .foregroundColor(.white)
                        .frame(width: 30, height: 30)
                        .background(Color.green)
                        .cornerRadius(15)
                }
                
                Button(action: { onReject(request.id) }) {
                    Image(systemName: "xmark")
                        .foregroundColor(.white)
                        .frame(width: 30, height: 30)
                        .background(Color.red)
                        .cornerRadius(15)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 好友行
struct FriendRow: View {
    let friend: Friend
    
    var body: some View {
        HStack {
            AsyncImage(url: URL(string: friend.avatarUrl ?? "")) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle().fill(Color.gray.opacity(0.3))
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(friend.remark ?? friend.username)
                    .font(.headline)
                Text(friend.username)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

// MARK: - 添加好友
struct AddFriendView: View {
    @Environment(\.dismiss) var dismiss
    @State private var username = ""
    @State private var message = ""
    @State private var searchResults: [User] = []
    @State private var isSearching = false
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("搜索用户")) {
                    TextField("用户名", text: $username)
                        .onChange(of: username) { _, newValue in
                            Task {
                                if newValue.count >= 2 {
                                    await searchUsers(query: newValue)
                                }
                            }
                        }
                }
                
                if !searchResults.isEmpty {
                    Section(header: Text("搜索结果")) {
                        ForEach(searchResults) { user in
                            Button(action: { sendRequest(user) }) {
                                HStack {
                                    Text(user.username)
                                    Spacer()
                                    Text("添加")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
                
                Section(header: Text("验证消息")) {
                    TextField("你好，我是...", text: $message, axis: .vertical)
                }
            }
            .navigationTitle("添加好友")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
    
    func searchUsers(query: String) async {
        isSearching = true
        // 调用 API 搜索用户
        try? await Task.sleep(nanoseconds: 500_000_000)
        isSearching = false
    }
    
    func sendRequest(_ user: User) {
        // 发送好友请求
        print("Sending request to: \(user.username)")
    }
}

// MARK: - 数据模型
struct Friend: Identifiable, Codable {
    let id: String
    let userId: String
    let username: String
    let avatarUrl: String?
    let remark: String?
    let friendSince: String
}

struct FriendRequest: Identifiable, Codable {
    let id: String
    let userId: String
    let username: String
    let avatarUrl: String?
    let message: String?
    let createdAt: String
}

struct User: Identifiable, Codable {
    let id: String
    let username: String
    let avatarUrl: String?
}

#Preview {
    FriendsView()
        .environmentObject(AppState())
}
