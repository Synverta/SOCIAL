//
//  DiscoverView.swift
//  三省六部 - 发现页面
//

import SwiftUI

struct DiscoverView: View {
    @EnvironmentObject var appState: AppState
    @State private var hotActivities: [Activity] = []
    @State private var recommendedUsers: [User] = []
    @State private var newActivities: [Activity] = []
    @State private var trending: [TrendingWord] = []
    @State private var selectedCategory: String?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // 搜索栏
                    SearchBar(placeholder: "搜索活动、用户")
                        .padding(.horizontal)
                    
                    // 热门标签
                    if !trending.isEmpty {
                        TrendingTagsView(tags: trending)
                            .padding(.horizontal)
                    }
                    
                    // 分类导航
                    CategoryNavigationView(selectedCategory: $selectedCategory)
                    
                    // 热门活动
                    SectionView(title: "🔥 热门活动", showMore: true) {
                        LazyVStack(spacing: 12) {
                            ForEach(hotActivities.prefix(5)) { activity in
                                ActivityCard(activity: activity)
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    // 推荐用户
                    SectionView(title: "👥 可能认识的人", showMore: true) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(recommendedUsers.prefix(10)) { user in
                                    UserCard(user: user)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // 最新活动
                    SectionView(title: "🆕 最新活动", showMore: true) {
                        LazyVStack(spacing: 12) {
                            ForEach(newActivities.prefix(5)) { activity in
                                ActivityCard(activity: activity)
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 20)
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("发现")
            .task {
                await loadData()
            }
        }
    }
    
    func loadData() async {
        // 加载发现页数据
        print("Loading discover data...")
    }
}

// MARK: - 搜索栏
struct SearchBar: View {
    let placeholder: String
    @State private var text = ""
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField(placeholder, text: $text)
        }
        .padding(10)
        .background(Color(.systemBackground))
        .cornerRadius(10)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// MARK: - 热门标签
struct TrendingTagsView: View {
    let tags: [TrendingWord]
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(tags) { tag in
                    Text("#\(tag.word)")
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue.opacity(0.1))
                        .foregroundColor(.blue)
                        .cornerRadius(16)
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - 分类导航
struct CategoryNavigationView: View {
    @Binding var selectedCategory: String?
    
    let categories = [
        Category(id: "sports", name: "运动", icon: "⚽"),
        Category(id: "food", name: "美食", icon: "🍜"),
        Category(id: "travel", name: "旅行", icon: "✈️"),
        Category(id: "culture", name: "文化", icon: "🎨"),
        Category(id: "tech", name: "科技", icon: "💻"),
        Category(id: "social", name: "社交", icon: "🎉")
    ]
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(categories) { category in
                    Button(action: { selectedCategory = category.id }) {
                        VStack(spacing: 8) {
                            Text(category.icon)
                                .font(.system(size: 32))
                            Text(category.name)
                                .font(.caption)
                                .foregroundColor(selectedCategory == category.id ? .blue : .primary)
                        }
                        .frame(width: 60)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedCategory == category.id ? Color.blue.opacity(0.1) : Color.clear)
                        )
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - 分区视图
struct SectionView<Content: View>: View {
    let title: String
    let showMore: Bool
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                if showMore {
                    Button("更多") {
                        // 查看更多
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                }
            }
            .padding(.horizontal)
            
            content
        }
    }
}

// MARK: - 活动卡片
struct ActivityCard: View {
    let activity: Activity
    
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 80, height: 80)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.title)
                    .font(.headline)
                    .lineLimit(2)
                
                if let location = activity.location {
                    HStack {
                        Image(systemName: "location")
                            .font(.caption)
                        Text(location)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack {
                    Label("\(activity.memberCount ?? 0)人", systemImage: "person.2")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

// MARK: - 用户卡片
struct UserCard: View {
    let user: User
    
    var body: some View {
        VStack(spacing: 8) {
            AsyncImage(url: URL(string: user.avatarUrl ?? "")) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle().fill(Color.gray.opacity(0.3))
            }
            .frame(width: 60, height: 60)
            .clipShape(Circle())
            
            Text(user.username)
                .font(.caption)
                .lineLimit(1)
            
            Button("关注") {
                // 关注用户
            }
            .font(.caption)
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(12)
        }
        .frame(width: 80)
    }
}

// MARK: - 数据模型
struct TrendingWord: Identifiable {
    let id = UUID()
    let word: String
    let count: Int
}

struct Category: Identifiable {
    let id: String
    let name: String
    let icon: String
}

#Preview {
    DiscoverView()
        .environmentObject(AppState())
}
