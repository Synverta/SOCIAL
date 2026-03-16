//
//  RecommendView.swift
//  三省六部 - 推荐页面
//

import SwiftUI

struct RecommendView: View {
    @EnvironmentObject var appState: AppState
    @State private var recommendedActivities: [RecommendedActivity] = []
    @State private var recommendedUsers: [RecommendedUser] = []
    @State private var isLoading = true
    @State private var refreshState = RefreshState.idle
    
    enum RefreshState {
        case idle
        case loading
        case success
    }
    
    var body: some View {
        NavigationView {
            Group {
                RefreshableScrollView(
                    onRefresh: { await loadData() },
                    state: $refreshState
                ) {
                    VStack(alignment: .leading, spacing: 20) {
                        // 每日推荐
                        DailyRecommendationSection()

                        // 基于兴趣推荐
                        if !recommendedActivities.isEmpty {
                            SectionView(title: "⭐ 为你推荐", showMore: false) {
                                LazyVStack(spacing: 12) {
                                    ForEach(recommendedActivities) { activity in
                                        RecommendedActivityCard(activity: activity)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }

                        // 可能认识的人
                        if !recommendedUsers.isEmpty {
                            SectionView(title: "👥 可能认识的人", showMore: false) {
                                LazyVStack(spacing: 12) {
                                    ForEach(recommendedUsers) { user in
                                        RecommendedUserRow(user: user)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }

                        // 空状态
                        if recommendedActivities.isEmpty && recommendedUsers.isEmpty {
                            EmptyStateView()
                        }

                        Spacer(minLength: 20)
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("推荐")
            .task {
                await loadData()
            }
        }
    }
    
    func loadData() async {
        isLoading = true
        // 调用推荐 API
        try? await Task.sleep(nanoseconds: 500_000_000)
        isLoading = false
    }
}

// MARK: - 每日推荐
struct DailyRecommendationSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("📅 每日精选", systemImage: "star.fill")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(0..<5) { index in
                        DailyRecommendationCard(index: index)
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}

struct DailyRecommendationCard: View {
    let index: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RoundedRectangle(cornerRadius: 12)
                .fill(
                    LinearGradient(
                        colors: [Color.blue, Color.purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 160, height: 100)
                .overlay(
                    Text("活动 \(index + 1)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                )
            
            Text("精彩活动推荐")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(width: 160)
    }
}

// MARK: - 推荐活动卡片
struct RecommendedActivityCard: View {
    let activity: RecommendedActivity
    
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 80, height: 80)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.title)
                    .font(.headline)
                    .lineLimit(2)
                
                HStack {
                    Label("\(activity.memberCount)人参加", systemImage: "person.2")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if let reason = activity.reason {
                    Text("推荐理由：\(reason)")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }
            
            Spacer()
            
            Button(action: {
                // 参加活动
            }) {
                Text("参加")
                    .font(.caption)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

// MARK: - 推荐用户行
struct RecommendedUserRow: View {
    let user: RecommendedUser
    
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
                
                if let mutualFriends = user.mutualFriends {
                    Text("\(mutualFriends) 个共同好友")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if let reason = user.reason {
                    Text("推荐：\(reason)")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }
            
            Spacer()
            
            Button(action: {
                // 添加好友
            }) {
                Text("关注")
                    .font(.caption)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 空状态
struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("暂无推荐")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("多参加活动，获取个性化推荐")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

// MARK: - 可刷新 ScrollView
struct RefreshableScrollView<Content: View>: UIViewRepresentable {
    let onRefresh: () async -> Void
    @Binding var state: RecommendView.RefreshState
    let content: Content

    init(
        onRefresh: @escaping () async -> Void,
        state: Binding<RecommendView.RefreshState>,
        @ViewBuilder content: () -> Content
    ) {
        self.onRefresh = onRefresh
        self._state = state
        self.content = content()
    }

    func makeUIView(context: Context) -> UIScrollView {
        let scrollView = UIScrollView()
        scrollView.refreshControl = context.coordinator.refreshControl

        let hostingController = UIHostingController(rootView: content)
        scrollView.addSubview(hostingController.view)
        context.coordinator.hostingController = hostingController

        return scrollView
    }

    func updateUIView(_ uiView: UIScrollView, context: Context) {
        context.coordinator.onRefresh = onRefresh
        context.coordinator.state = state

        if let hostingController = context.coordinator.hostingController {
            hostingController.rootView = content
            hostingController.view.frame = uiView.bounds
            uiView.contentSize = hostingController.view.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(state: $state)
    }

    class Coordinator: NSObject {
        let refreshControl = UIRefreshControl()
        var onRefresh: () async -> Void = {}
        @Binding var state: RecommendView.RefreshState
        var hostingController: UIHostingController<Content>?

        init(state: Binding<RecommendView.RefreshState>) {
            _state = state
            super.init()
            refreshControl.addTarget(self, action: #selector(refresh), for: .valueChanged)
        }

        @objc func refresh() {
            Task {
                await onRefresh()
                DispatchQueue.main.async {
                    self.refreshControl.endRefreshing()
                }
            }
        }
    }
}

// MARK: - 数据模型
struct RecommendedActivity: Identifiable {
    let id: String
    let title: String
    let memberCount: Int
    let reason: String?
}

struct RecommendedUser: Identifiable {
    let id: String
    let username: String
    let avatarUrl: String?
    let mutualFriends: Int?
    let reason: String?
}

#Preview {
    RecommendView()
        .environmentObject(AppState())
        .environmentObject(AuthViewModel())
}
