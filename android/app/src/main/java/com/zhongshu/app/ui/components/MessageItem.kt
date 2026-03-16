package com.zhongshu.app.ui.components

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.zhongshu.app.viewmodel.ChatMessage

/**
 * 中书省 · 消息组件
 * 用于在聊天室中显示单条消息
 * 
 * @author 中书省
 * @version 1.0.0
 * @since 2026-03-16
 */
@Composable
fun MessageItem(
    message: ChatMessage,
    modifier: Modifier = Modifier,
    isCurrentUser: Boolean = false // TODO: 从 AuthViewModel 获取当前用户 ID 进行比较
) {
    Row(
        modifier = modifier.fillMaxWidth(),
        horizontalArrangement = if (isCurrentUser) Arrangement.End else Arrangement.Start
    ) {
        Column(
            horizontalAlignment = if (isCurrentUser) Alignment.End else Alignment.Start,
            modifier = Modifier.widthIn(max = 280.dp)
        ) {
            // 发送者名称（群聊时显示）
            if (!isCurrentUser) {
                Text(
                    text = message.senderName,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(start = 4.dp, bottom = 4.dp)
                )
            }

            // 消息气泡
            Surface(
                shape = if (isCurrentUser) {
                    MaterialTheme.shapes.medium.copy(
                        topEnd = MaterialTheme.shapes.medium.topEnd,
                        topStart = MaterialTheme.shapes.medium.topStart,
                        bottomEnd = MaterialTheme.shapes.medium.bottomEnd.copy(topStart = 0.dp),
                        bottomStart = MaterialTheme.shapes.medium.bottomStart
                    )
                } else {
                    MaterialTheme.shapes.medium.copy(
                        topStart = MaterialTheme.shapes.medium.topStart,
                        topEnd = MaterialTheme.shapes.medium.topEnd,
                        bottomStart = MaterialTheme.shapes.medium.bottomStart.copy(topEnd = 0.dp),
                        bottomEnd = MaterialTheme.shapes.medium.bottomEnd
                    )
                },
                color = if (isCurrentUser) {
                    MaterialTheme.colorScheme.primary
                } else {
                    MaterialTheme.colorScheme.surfaceVariant
                },
                shadowElevation = 2.dp
            ) {
                Column(
                    modifier = Modifier.padding(12.dp)
                ) {
                    Text(
                        text = message.content,
                        style = MaterialTheme.typography.bodyLarge,
                        color = if (isCurrentUser) {
                            MaterialTheme.colorScheme.onPrimary
                        } else {
                            MaterialTheme.colorScheme.onSurfaceVariant
                        }
                    )
                }
            }

            // 消息时间
            if (message.timestamp.isNotEmpty()) {
                Text(
                    text = formatTime(message.timestamp),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(top = 4.dp, start = 4.dp, end = 4.dp)
                )
            }
        }
    }
}

/**
 * 格式化时间显示
 * TODO: 实现更完善的时间格式化逻辑
 */
private fun formatTime(timestamp: String): String {
    return if (timestamp.isNotEmpty()) {
        // 简单处理：直接返回原时间戳
        // 实际项目中应该解析时间戳并格式化为 "HH:mm" 或 "昨天" 等
        timestamp
    } else {
        ""
    }
}
