package com.zhongshu.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.tooling.preview.Preview
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import com.zhongshu.app.ui.theme.ZhongshuAppTheme
import com.zhongshu.app.ui.auth.LoginScreen
import com.zhongshu.app.ui.auth.RegisterScreen
import com.zhongshu.app.ui.chat.ChatListScreen
import com.zhongshu.app.ui.chat.ChatRoomScreen

/**
 * 中书省 · 三省六部制移动端应用
 * 主活动入口
 * 
 * @author 中书省
 * @version 1.0.0
 * @since 2026-03-15
 */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            ZhongshuAppTheme {
                ZhongshuApp()
            }
        }
    }
}

@Composable
fun ZhongshuApp() {
    val navController = rememberNavController()
    var selectedTab by remember { mutableStateOf(0) }
    var isLoggedIn by remember { mutableStateOf(false) }
    var showAuth by remember { mutableStateOf(false) }

    // 检查登录状态（简化版本，实际应从 DataStore 读取）
    LaunchedEffect(Unit) {
        // TODO: 从 SharedPreferences 检查登录状态
        // isLoggedIn = authViewModel.checkLoginStatus(context)
    }

    Scaffold(
        bottomBar = {
            if (!showAuth) {
                NavigationBar {
                    NavigationBarItem(
                        icon = { Icon(Icons.Default.Home, contentDescription = "首页") },
                        label = { Text("首页") },
                        selected = selectedTab == 0,
                        onClick = {
                            selectedTab = 0
                            navController.navigate("home")
                        }
                    )
                    NavigationBarItem(
                        icon = { Icon(Icons.Default.Assignment, contentDescription = "任务") },
                        label = { Text("任务") },
                        selected = selectedTab == 1,
                        onClick = {
                            selectedTab = 1
                            navController.navigate("tasks")
                        }
                    )
                    NavigationBarItem(
                        icon = { Icon(Icons.Default.Description, contentDescription = "文书") },
                        label = { Text("文书") },
                        selected = selectedTab == 2,
                        onClick = {
                            selectedTab = 2
                            navController.navigate("documents")
                        }
                    )
                    NavigationBarItem(
                        icon = { Icon(Icons.Default.Person, contentDescription = "我的") },
                        label = { Text("我的") },
                        selected = selectedTab == 3,
                        onClick = {
                            selectedTab = 3
                            navController.navigate("profile")
                        }
                    )
                    NavigationBarItem(
                        icon = { Icon(Icons.Default.Group, contentDescription = "群聊") },
                        label = { Text("群聊") },
                        selected = selectedTab == 4,
                        onClick = {
                            selectedTab = 4
                            if (isLoggedIn) {
                                navController.navigate("chat_list")
                            } else {
                                showAuth = true
                                navController.navigate("login")
                            }
                        }
                    )
                }
            }
        }
    ) { innerPadding ->
        NavHost(
            navController = navController,
            startDestination = if (showAuth) "login" else "home",
            modifier = Modifier.padding(innerPadding)
        ) {
            // 认证相关
            composable("login") {
                LoginScreen(
                    onLoginSuccess = {
                        isLoggedIn = true
                        showAuth = false
                        navController.navigate("home") {
                            popUpTo("login") { inclusive = true }
                        }
                    },
                    onNavigateToRegister = {
                        navController.navigate("register")
                    }
                )
            }
            composable("register") {
                RegisterScreen(
                    onRegisterSuccess = {
                        isLoggedIn = true
                        showAuth = false
                        navController.navigate("home") {
                            popUpTo("register") { inclusive = true }
                        }
                    },
                    onNavigateToLogin = {
                        navController.popBackStack()
                    }
                )
            }
            
            // 主功能
            composable("home") { HomeScreen() }
            composable("tasks") { TasksScreen() }
            composable("documents") { DocumentsScreen() }
            composable("profile") { ProfileScreen() }
            
            // 群聊相关
            composable("chat_list") {
                ChatListScreen(
                    onGroupSelected = { groupId ->
                        navController.navigate("chat_room/$groupId")
                    },
                    onNavigateBack = {
                        navController.popBackStack()
                    }
                )
            }
            composable("chat_room/{groupId}") { backStackEntry ->
                val groupId = backStackEntry.arguments?.getString("groupId") ?: return@composable
                ChatRoomScreen(
                    groupId = groupId,
                    onNavigateBack = {
                        navController.popBackStack()
                    }
                )
            }
        }
    }
}

@Composable
fun HomeScreen() {
    Surface(
        modifier = Modifier.fillMaxSize(),
        color = MaterialTheme.colorScheme.background
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Text(
                text = "中书省",
                style = MaterialTheme.typography.headlineLarge,
                color = MaterialTheme.colorScheme.primary
            )
            Spacer(modifier = Modifier.height(16.dp))
            Text(
                text = "奉天承运，皇帝诏曰",
                style = MaterialTheme.typography.bodyLarge
            )
            Spacer(modifier = Modifier.height(32.dp))
            Card(
                modifier = Modifier.fillMaxWidth(),
                elevation = CardDefaults.cardElevation(defaultElevation = 4.dp)
            ) {
                Column(modifier = Modifier.padding(16.dp)) {
                    Text(
                        text = "今日待办",
                        style = MaterialTheme.typography.titleMedium
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    Text(
                        text = "• 起草诏书 3 份\n• 审议奏折 5 份\n• 传达旨意 2 道",
                        style = MaterialTheme.typography.bodyMedium
                    )
                }
            }
        }
    }
}

@Composable
fun TasksScreen() {
    Surface(modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(24.dp),
            verticalArrangement = Arrangement.Center
        ) {
            Text(
                text = "任务管理",
                style = MaterialTheme.typography.headlineMedium
            )
            Spacer(modifier = Modifier.height(16.dp))
            Text("任务列表功能开发中…")
        }
    }
}

@Composable
fun DocumentsScreen() {
    Surface(modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(24.dp),
            verticalArrangement = Arrangement.Center
        ) {
            Text(
                text = "文书管理",
                style = MaterialTheme.typography.headlineMedium
            )
            Spacer(modifier = Modifier.height(16.dp))
            Text("文书列表功能开发中…")
        }
    }
}

@Composable
fun ProfileScreen() {
    Surface(modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(24.dp),
            verticalArrangement = Arrangement.Center
        ) {
            Text(
                text = "个人中心",
                style = MaterialTheme.typography.headlineMedium
            )
            Spacer(modifier = Modifier.height(16.dp))
            Text("用户信息功能开发中…")
        }
    }
}

@Preview(showBackground = true)
@Composable
fun HomeScreenPreview() {
    ZhongshuAppTheme {
        HomeScreen()
    }
}
