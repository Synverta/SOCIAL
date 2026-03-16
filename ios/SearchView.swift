//
//  SearchView.swift
//  三省六部 - 搜索页面
//

import SwiftUI

struct SearchView: View {
    @EnvironmentObject var appState: AppState
    @State private var searchText = ""
    @State private var searchResults: SearchResults?
    @State private var searchHistory: [SearchHistoryItem] = []
    @State private var isSearching = false
    @State private var selectedTab: SearchTab = .all
    
    enum SearchTab: String, CaseIterable {
        case all = "全部"
        case activities = "活动"
        case users = "用户"
        case photos = "照片"
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // 搜索栏
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("搜索活动、用户、照片", text: $searchText)
                        .onChange(of: searchText) { _, newValue in
                            Task {
                                if newValue.count >= 1 {
                                    await performSearch(query: newValue)
                                } else {
                                    searchResults = nil
                                }
                            }
                        }
                    
                    if !searchText.isEmpty {
                        Button(action: {
                            searchText = ""
                            searchResults = nil
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(10)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding()
                
                // 分类 Tab
                if searchResults != nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(SearchTab.allCases, id: \.self) { tab in
                                Button(action: { selectedTab = tab }) {
                                    Text(tab.rawValue)
                                        .font(.subheadline)
                                        .fontWeight(selectedTab == tab ? .semibold : .regular)
                                        .foregroundColor(selectedTab == tab ? .blue : .secondary)
                                        .padding(.vertical, 4)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                
                // 搜索结果
                if isSearching {
                    ProgressView()
                        .padding()
                } else if let results = searchResults {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            if selectedTab == .all || selectedTab == .activities {
                                if !results.activities.isEmpty {
                                    Section(header: Text("活动")) {
                                        ForEach(results.activities) { activity in
                                            ActivitySearchResultRow(activity: activity)
                                        }
                                    }
                                }
                            }
                            
                            if selectedTab == .all || selectedTab == .users {
                                if !results.users.isEmpty {
                                    Section(header: Text("用户")) {
                                        ForEach(results.users) { user in
                                            UserSearchResultRow(user: user)
                                        }
                                    }
                                }
                            }
                            
                            if selectedTab == .all || selectedTab == .photos {
                                if !results.photos.isEmpty {
                                    Section(header: Text("照片")) {
                                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                                            ForEach(results.photos) { photo in
                                                PhotoSearchResultCell(photo: photo)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                } else {
                    // 搜索历史
                    VStack {
                        HStack {
                            Text("搜索历史")
                                .font(.headline)
                            Spacer()
                            Button("清除") {
                                clearHistory()
                            }
                            .font(.caption)
                            .foregroundColor(.red)
                        }
                        .padding(.horizontal)
                        
                        if searchHistory.isEmpty {
                            Text("暂无搜索历史")
                                .foregroundColor(.secondary)
                                .padding()
                        } else {
                            ForEach(searchHistory) { item in
                                Button(action: {
                                    searchText = item.query
                                    Task {
                                        await performSearch(query: item.query)
                                    }
                                }) {
                                    HStack {
                                        Image(systemName: "clock")
                                            .foregroundColor(.secondary)
                                        Text(item.query)
                                        Spacer()
                                    }
                                    .padding()
                                }
                            }
                        }
                        
                        Spacer()
                    }
                    .padding(.top)
                }
            }
            .navigationTitle("搜索")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await loadSearchHistory()
            }
        }
    }
    
    func performSearch(query: String) async {
        isSearching = true
        // 调用搜索 API
        try? await Task.sleep(nanoseconds: 300_000_000)
        
        // 模拟搜索结果
        searchResults = SearchResults(
            activities: [],
            users: [],
            photos: []
        )
        isSearching = false
    }
    
    func loadSearchHistory() async {
        // 加载搜索历史
    }
    
    func clearHistory() {
        searchHistory.removeAll()
    }
}

// MARK: - 搜索结果行
struct ActivitySearchResultRow: View {
    let activity: Activity
    
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 60, height: 60)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.title)
                    .font(.headline)
                    .lineLimit(2)
                
                HStack {
                    if let location = activity.location {
                        Label(location, systemImage: "location")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

struct UserSearchResultRow: View {
    let user: User
    
    var body: some View {
        HStack {
            AsyncImage(url: URL(string: user.avatarUrl ?? "")) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle().fill(Color.gray.opacity(0.3))
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(user.username)
                    .font(.headline)
            }
            
            Spacer()
            
            Button("添加") {
                // 添加好友
            }
            .font(.caption)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(12)
        }
        .padding(.vertical, 4)
    }
}

struct PhotoSearchResultCell: View {
    let photo: Photo
    
    var body: some View {
        AsyncImage(url: URL(string: photo.filePath)) { image in
            image.resizable().aspectRatio(contentMode: .fill)
        } placeholder: {
            Rectangle().fill(Color.gray.opacity(0.2))
        }
        .aspectRatio(1, contentMode: .fill)
        .clipped()
    }
}

// MARK: - 数据模型
struct SearchResults {
    let activities: [Activity]
    let users: [User]
    let photos: [Photo]
}

struct SearchHistoryItem: Identifiable {
    let id = UUID()
    let query: String
    let timestamp: Date
}

#Preview {
    SearchView()
        .environmentObject(AppState())
}
