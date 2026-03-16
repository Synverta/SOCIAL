package com.zhongshu.app.viewmodel

import android.content.Context
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * 中书省 · 群聊 ViewModel
 * 负责群聊列表、消息发送、腾讯云 IM 集成
 * 
 * @author 中书省
 * @version 1.0.0
 * @since 2026-03-16
 */
class ChatViewModel : ViewModel() {

    private val _chatState = MutableStateFlow<ChatState>(ChatState.Idle)
    val chatState: StateFlow<ChatState> = _chatState

    private val _groups = MutableStateFlow<List<ChatGroup>>(emptyList())
    val groups: StateFlow<List<ChatGroup>> = _groups

    private val _currentGroup = MutableStateFlow<ChatGroup?>(null)
    val currentGroup: StateFlow<ChatGroup?> = _currentGroup

    private val _messages = MutableStateFlow<List<ChatMessage>>(emptyList())
    val messages: StateFlow<List<ChatMessage>> = _messages

    // API 基础 URL（Android 模拟器访问宿主机请使用 10.0.2.2）
    private val baseUrl = "http://10.0.2.2:3000/api"

    /**
     * 获取群聊列表
     */
    fun loadGroups(context: Context) {
        viewModelScope.launch {
            _chatState.value = ChatState.Loading
            try {
                val token = getToken(context) ?: run {
                    _chatState.value = ChatState.Error("未登录")
                    return@launch
                }

                val url = URL("$baseUrl/chat/groups")
                val connection = url.openConnection() as HttpURLConnection
                connection.requestMethod = "GET"
                connection.setRequestProperty("Authorization", "Bearer $token")
                connection.setRequestProperty("Content-Type", "application/json")

                val responseCode = connection.responseCode
                if (responseCode == HttpURLConnection.HTTP_OK) {
                    val response = connection.inputStream.bufferedReader().use { it.readText() }
                    val jsonArray = JSONArray(response)
                    val groupList = mutableListOf<ChatGroup>()
                    
                    for (i in 0 until jsonArray.length()) {
                        val json = jsonArray.getJSONObject(i)
                        groupList.add(
                            ChatGroup(
                                id = json.getString("id"),
                                name = json.getString("name"),
                                memberCount = json.optInt("memberCount", 0),
                                lastMessage = json.optString("lastMessage", ""),
                                lastMessageTime = json.optString("lastMessageTime", "")
                            )
                        )
                    }
                    
                    _groups.value = groupList
                    _chatState.value = ChatState.Success
                } else {
                    _chatState.value = ChatState.Error("获取群列表失败")
                }
                connection.disconnect()
            } catch (e: Exception) {
                _chatState.value = ChatState.Error(e.message ?: "网络错误")
            }
        }
    }

    /**
     * 加入群聊
     */
    fun joinGroup(groupId: String, context: Context) {
        viewModelScope.launch {
            _chatState.value = ChatState.Loading
            try {
                val token = getToken(context) ?: run {
                    _chatState.value = ChatState.Error("未登录")
                    return@launch
                }

                // 获取 UserSig
                val userSig = getUserSig(context, token)
                if (userSig == null) {
                    _chatState.value = ChatState.Error("获取签名失败")
                    return@launch
                }

                // TODO: 使用腾讯云 IM SDK 加入群聊
                // TIMManager.getInstance().joinGroup(groupId, callback)

                val url = URL("$baseUrl/chat/groups/$groupId")
                val connection = url.openConnection() as HttpURLConnection
                connection.requestMethod = "GET"
                connection.setRequestProperty("Authorization", "Bearer $token")

                val responseCode = connection.responseCode
                if (responseCode == HttpURLConnection.HTTP_OK) {
                    val response = connection.inputStream.bufferedReader().use { it.readText() }
                    val json = JSONObject(response)
                    _currentGroup.value = ChatGroup(
                        id = json.getString("id"),
                        name = json.getString("name"),
                        memberCount = json.optInt("memberCount", 0),
                        lastMessage = "",
                        lastMessageTime = ""
                    )
                    _chatState.value = ChatState.Success
                } else {
                    _chatState.value = ChatState.Error("加入群聊失败")
                }
                connection.disconnect()
            } catch (e: Exception) {
                _chatState.value = ChatState.Error(e.message ?: "网络错误")
            }
        }
    }

    /**
     * 发送消息
     */
    fun sendMessage(groupId: String, content: String, context: Context) {
        viewModelScope.launch {
            if (content.isBlank()) return@launch
            
            try {
                val token = getToken(context) ?: run {
                    _chatState.value = ChatState.Error("未登录")
                    return@launch
                }

                val url = URL("$baseUrl/chat/groups/$groupId/messages")
                val connection = url.openConnection() as HttpURLConnection
                connection.requestMethod = "POST"
                connection.setRequestProperty("Authorization", "Bearer $token")
                connection.setRequestProperty("Content-Type", "application/json")
                connection.doOutput = true

                val jsonBody = JSONObject().apply {
                    put("content", content)
                    put("type", "text")
                }

                connection.outputStream.use { os ->
                    os.write(jsonBody.toString().toByteArray())
                }

                val responseCode = connection.responseCode
                if (responseCode == HttpURLConnection.HTTP_OK || responseCode == HttpURLConnection.HTTP_CREATED) {
                    val response = connection.inputStream.bufferedReader().use { it.readText() }
                    val json = JSONObject(response)
                    val newMessage = ChatMessage(
                        id = json.optString("id", ""),
                        senderId = json.optString("senderId", ""),
                        senderName = json.optString("senderName", ""),
                        content = content,
                        timestamp = json.optString("timestamp", ""),
                        type = "text"
                    )
                    
                    _messages.value = _messages.value + newMessage
                    _chatState.value = ChatState.Success
                } else {
                    _chatState.value = ChatState.Error("发送消息失败")
                }
                connection.disconnect()
            } catch (e: Exception) {
                _chatState.value = ChatState.Error(e.message ?: "网络错误")
            }
        }
    }

    /**
     * 加载群聊消息
     */
    fun loadMessages(groupId: String, context: Context) {
        viewModelScope.launch {
            _chatState.value = ChatState.Loading
            try {
                val token = getToken(context) ?: run {
                    _chatState.value = ChatState.Error("未登录")
                    return@launch
                }

                val url = URL("$baseUrl/chat/groups/$groupId/messages")
                val connection = url.openConnection() as HttpURLConnection
                connection.requestMethod = "GET"
                connection.setRequestProperty("Authorization", "Bearer $token")

                val responseCode = connection.responseCode
                if (responseCode == HttpURLConnection.HTTP_OK) {
                    val response = connection.inputStream.bufferedReader().use { it.readText() }
                    val jsonArray = JSONArray(response)
                    val messageList = mutableListOf<ChatMessage>()
                    
                    for (i in 0 until jsonArray.length()) {
                        val json = jsonArray.getJSONObject(i)
                        messageList.add(
                            ChatMessage(
                                id = json.optString("id", ""),
                                senderId = json.optString("senderId", ""),
                                senderName = json.optString("senderName", ""),
                                content = json.getString("content"),
                                timestamp = json.optString("timestamp", ""),
                                type = json.optString("type", "text")
                            )
                        )
                    }
                    
                    _messages.value = messageList
                    _chatState.value = ChatState.Success
                } else {
                    _chatState.value = ChatState.Error("加载消息失败")
                }
                connection.disconnect()
            } catch (e: Exception) {
                _chatState.value = ChatState.Error(e.message ?: "网络错误")
            }
        }
    }

    /**
     * 获取腾讯云 UserSig
     */
    private suspend fun getUserSig(context: Context, token: String): String? {
        return try {
            val url = URL("$baseUrl/chat/getsig")
            val connection = url.openConnection() as HttpURLConnection
            connection.requestMethod = "GET"
            connection.setRequestProperty("Authorization", "Bearer $token")

            val responseCode = connection.responseCode
            if (responseCode == HttpURLConnection.HTTP_OK) {
                val response = connection.inputStream.bufferedReader().use { it.readText() }
                val json = JSONObject(response)
                json.getString("userSig")
            } else {
                null
            }
        } catch (e: Exception) {
            null
        }
    }

    /**
     * 获取保存的 Token
     */
    private fun getToken(context: Context): String? {
        val prefs = context.getSharedPreferences("zhongshu_app_prefs", Context.MODE_PRIVATE)
        return prefs.getString("jwt_token", null)
    }

    /**
     * 退出当前群聊
     */
    fun leaveCurrentGroup() {
        _currentGroup.value = null
        _messages.value = emptyList()
    }
}

/**
 * 群聊状态
 */
sealed class ChatState {
    object Idle : ChatState()
    object Loading : ChatState()
    object Success : ChatState()
    data class Error(val message: String) : ChatState()
}

/**
 * 群聊信息
 */
data class ChatGroup(
    val id: String,
    val name: String,
    val memberCount: Int,
    val lastMessage: String,
    val lastMessageTime: String
)

/**
 * 聊天消息
 */
data class ChatMessage(
    val id: String,
    val senderId: String,
    val senderName: String,
    val content: String,
    val timestamp: String,
    val type: String
)
