//
//  ContentView.swift
//  三省六部 - 主界面
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationView {
            List(appState.activities) { activity in
                Text(activity.title)
                    .font(.headline)
                if let location = activity.location {
                    Text(location)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("活动")
        }
        .task {
            await appState.fetchActivities()
        }
    }
}

// MARK: - 活动列表
struct ActivityListView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingCreateActivity = false
    
    var body: some View {
        NavigationView {
            List {
                ForEach(appState.activities) { activity in
                    NavigationLink(destination: ActivityDetailView(activity: activity)) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(activity.title)
                                .font(.headline)
                            if let location = activity.location {
                                Text(location)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Text("创建者：\(activity.creatorId.prefix(8))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("活动")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingCreateActivity = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingCreateActivity) {
                CreateActivityView()
            }
        }
    }
}

// MARK: - 创建活动
struct CreateActivityView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var appState: AppState
    
    @State private var title = ""
    @State private var description = ""
    @State private var location = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("基本信息")) {
                    TextField("活动标题", text: $title)
                    TextField("活动描述", text: $description)
                }
                
                Section(header: Text("地点与时间")) {
                    TextField("地点", text: $location)
                }
            }
            .navigationTitle("创建活动")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: create) {
                        if isLoading {
                            ProgressView()
                        } else {
                            Text("创建")
                        }
                    }
                    .disabled(title.isEmpty || isLoading)
                }
            }
        }
    }
    
    func create() {
        isLoading = true
        
        Task {
            do {
                let activity = try await appState.createActivity(
                    title: title,
                    description: description,
                    location: location.isEmpty ? nil : location,
                    startTime: nil,
                    endTime: nil
                )
                appState.activities.insert(activity, at: 0)
                dismiss()
            } catch {
                errorMessage = "创建失败：\(error.localizedDescription)"
            }
            isLoading = false
        }
    }
}

// MARK: - 活动详情
struct ActivityDetailView: View {
    let activity: Activity
    @EnvironmentObject var appState: AppState
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            ChatView(authViewModel: AuthViewModel())
                .tabItem {
                    Label("群聊", systemImage: "message.fill")
                }
                .tag(0)
            
            PhotoGridView(activityId: activity.id)
                .tabItem {
                    Label("照片", systemImage: "photo")
                }
                .tag(1)
            
            ActivityInfoView(activity: activity)
                .tabItem {
                    Label("详情", systemImage: "info.circle")
                }
                .tag(2)
        }
        .navigationTitle(activity.title)
    }
}

// MARK: - 照片网格
struct PhotoGridView: View {
    let activityId: String
    @EnvironmentObject var appState: AppState
    @State private var photos: [Photo] = []
    @State private var showingImagePicker = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                    ForEach(photos) { photo in
                        AsyncImage(url: URL(string: "http://localhost:3000\(photo.filePath)")) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Color.gray
                        }
                        .frame(height: 100)
                        .clipped()
                    }
                }
                .padding()
            }
            .navigationTitle("照片")
            .toolbar {
                ToolbarItem {
                    Button(action: { showingImagePicker = true }) {
                        Image(systemName: "camera.fill")
                    }
                }
            }
        }
        .task {
            await loadPhotos()
        }
    }
    
    func loadPhotos() async {
        // 加载照片列表
    }
}

// MARK: - 活动信息
struct ActivityInfoView: View {
    let activity: Activity
    
    var body: some View {
        List {
            Section(header: Text("基本信息")) {
                Label("标题", systemImage: "text.alignleft").overlay(Text(activity.title), alignment: .trailing)
                if let description = activity.description {
                    Label("描述", systemImage: "text.quote").overlay(Text(description), alignment: .trailing)
                }
            }
            
            Section(header: Text("时间地点")) {
                if let location = activity.location {
                    Label("地点", systemImage: "location").overlay(Text(location), alignment: .trailing)
                }
                Label("创建时间", systemImage: "clock").overlay(Text(activity.createdAt), alignment: .trailing)
            }
            
            Section(header: Text("成员")) {
                Text("\(activity.members.count) 人")
            }
        }
    }
}

// MARK: - 聊天列表（消息 tab）
struct ChatListView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationView {
            List(appState.activities) { activity in
                NavigationLink(destination: ChatView(authViewModel: AuthViewModel())) {
                    VStack(alignment: .leading) {
                        Text(activity.title)
                            .font(.headline)
                        Text("最后一条消息...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("消息")
        }
    }
}

// MARK: - 照片画廊（照片 tab）
struct PhotoGalleryView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationView {
            Text("所有活动照片")
                .navigationTitle("照片")
        }
    }
}

// MARK: - 个人中心
struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("账户")) {
                    if let user = appState.currentUser {
                        Text("用户名：\(user.username)")
                        Text("ID: \(user.id.prefix(8))")
                    }
                }
                
                Section {
                    Button("退出登录", role: .destructive) {
                        UserDefaults.standard.removeObject(forKey: "user")
                        appState.currentUser = nil
                    }
                }
            }
            .navigationTitle("我的")
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
