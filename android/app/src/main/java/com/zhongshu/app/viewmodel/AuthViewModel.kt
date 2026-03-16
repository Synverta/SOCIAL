package com.zhongshu.app.viewmodel

import android.content.Context
import android.content.SharedPreferences
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * 中书省 · 认证 ViewModel
 * 负责用户登录、注册、Token 管理
 * 
 * @author 中书省
 * @version 1.0.0
 * @since 2026-03-16
 */
class AuthViewModel : ViewModel() {

    private val _authState = MutableStateFlow<AuthState>(AuthState.Idle)
    val authState: StateFlow<AuthState> = _authState

    private val _currentUser = MutableStateFlow<User?>(null)
    val currentUser: StateFlow<User?> = _currentUser

    // API 基础 URL（Android 模拟器访问宿主机请使用 10.0.2.2）
    private val baseUrl = "http://10.0.2.2:3000/api"

    /**
     * 用户登录
     */
    fun login(username: String, password: String, context: Context) {
        viewModelScope.launch {
            _authState.value = AuthState.Loading
            try {
                val url = URL("$baseUrl/auth/login")
                val connection = url.openConnection() as HttpURLConnection
                connection.requestMethod = "POST"
                connection.setRequestProperty("Content-Type", "application/json")
                connection.doOutput = true

                val jsonBody = JSONObject().apply {
                    put("username", username)
                    put("password", password)
                }

                connection.outputStream.use { os ->
                    os.write(jsonBody.toString().toByteArray())
                }

                val responseCode = connection.responseCode
                if (responseCode == HttpURLConnection.HTTP_OK) {
                    val response = connection.inputStream.bufferedReader().use { it.readText() }
                    val jsonResponse = JSONObject(response)
                    val token = jsonResponse.getString("token")
                    val user = User(
                        id = jsonResponse.optString("userId", ""),
                        username = username
                    )

                    // 保存 Token 到 SharedPreferences
                    saveToken(context, token)
                    _currentUser.value = user
                    _authState.value = AuthState.Success(token)
                } else {
                    val errorBody = connection.errorStream?.bufferedReader()?.use { it.readText() } ?: "登录失败"
                    _authState.value = AuthState.Error(errorBody)
                }
                connection.disconnect()
            } catch (e: Exception) {
                _authState.value = AuthState.Error(e.message ?: "网络错误")
            }
        }
    }

    /**
     * 用户注册
     */
    fun register(username: String, password: String, confirmPassword: String, context: Context) {
        viewModelScope.launch {
            if (password != confirmPassword) {
                _authState.value = AuthState.Error("两次输入的密码不一致")
                return@launch
            }

            _authState.value = AuthState.Loading
            try {
                val url = URL("$baseUrl/auth/register")
                val connection = url.openConnection() as HttpURLConnection
                connection.requestMethod = "POST"
                connection.setRequestProperty("Content-Type", "application/json")
                connection.doOutput = true

                val jsonBody = JSONObject().apply {
                    put("username", username)
                    put("password", password)
                }

                connection.outputStream.use { os ->
                    os.write(jsonBody.toString().toByteArray())
                }

                val responseCode = connection.responseCode
                if (responseCode == HttpURLConnection.HTTP_OK || responseCode == HttpURLConnection.HTTP_CREATED) {
                    val response = connection.inputStream.bufferedReader().use { it.readText() }
                    val jsonResponse = JSONObject(response)
                    val token = jsonResponse.getString("token")
                    val user = User(
                        id = jsonResponse.optString("userId", ""),
                        username = username
                    )

                    // 保存 Token 到 SharedPreferences
                    saveToken(context, token)
                    _currentUser.value = user
                    _authState.value = AuthState.Success(token)
                } else {
                    val errorBody = connection.errorStream?.bufferedReader()?.use { it.readText() } ?: "注册失败"
                    _authState.value = AuthState.Error(errorBody)
                }
                connection.disconnect()
            } catch (e: Exception) {
                _authState.value = AuthState.Error(e.message ?: "网络错误")
            }
        }
    }

    /**
     * 退出登录
     */
    fun logout(context: Context) {
        clearToken(context)
        _currentUser.value = null
        _authState.value = AuthState.Idle
    }

    /**
     * 检查是否已登录
     */
    fun checkLoginStatus(context: Context): Boolean {
        val token = getToken(context)
        return token != null && token.isNotEmpty()
    }

    /**
     * 获取保存的 Token
     */
    fun getToken(context: Context): String? {
        val prefs: SharedPreferences = context.getSharedPreferences("zhongshu_app_prefs", Context.MODE_PRIVATE)
        return prefs.getString("jwt_token", null)
    }

    /**
     * 保存 Token
     */
    private fun saveToken(context: Context, token: String) {
        val prefs: SharedPreferences = context.getSharedPreferences("zhongshu_app_prefs", Context.MODE_PRIVATE)
        prefs.edit().putString("jwt_token", token).apply()
    }

    /**
     * 清除 Token
     */
    private fun clearToken(context: Context) {
        val prefs: SharedPreferences = context.getSharedPreferences("zhongshu_app_prefs", Context.MODE_PRIVATE)
        prefs.edit().remove("jwt_token").apply()
    }
}

/**
 * 认证状态
 */
sealed class AuthState {
    object Idle : AuthState()
    object Loading : AuthState()
    data class Success(val token: String) : AuthState()
    data class Error(val message: String) : AuthState()
}

/**
 * 用户信息
 */
data class User(
    val id: String,
    val username: String
)
