/**
 * 腾讯云 IM 集成模块
 * 提供群聊相关 API：UserSig 生成、创建群聊、发送消息、获取历史消息、撤回/删除/编辑消息
 */

const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const config = require('../config/tencent-im');

/**
 * 生成 UserSig（用户签名）
 * UserSig 是腾讯云 IM 的用户登录凭证，前端需要使用 UserSig 连接到 IM 服务
 * 
 * @param {string} userId - 用户 ID
 * @returns {string} UserSig
 */
function generateUserSig(userId) {
  if (!config.SDKAppID || !config.SecretKey) {
    throw new Error('腾讯云 IM 配置不完整，请检查 SDKAppID 和 SecretKey 是否已配置');
  }

  const time = Math.floor(Date.now() / 1000);
  const payload = {
    'TLS.ver': '2.0',
    'TLS.identifier': userId,
    'TLS.sdkappid': parseInt(config.SDKAppID),
    'TLS.expire': config.ExpireTime,
    'TLS.time': time
  };

  // 使用 HMAC-SHA256 签名
  const signature = crypto
    .createHmac('sha256', config.SecretKey)
    .update(JSON.stringify(payload))
    .digest('base64');

  payload['TLS.sig'] = signature;

  // 生成 JWT
  const userSig = jwt.sign(payload, config.SecretKey, {
    algorithm: 'HS256',
    noTimestamp: true
  });

  return userSig;
}

/**
 * 生成腾讯云 IM REST API 请求签名（管理员接口使用）
 * 
 * @param {string} userId - 管理员用户 ID
 * @returns {string} UserSig
 */
function generateAdminSig(userId = 'administrator') {
  return generateUserSig(userId);
}

/**
 * 构建腾讯云 IM REST API URL
 * 
 * @param {string} serviceName - 服务名称（如：im_open_login_svc）
 * @param {string} commandName - 命令名称（如：UserSig）
 * @returns {string} 完整的 API URL
 */
function buildApiUrl(serviceName, commandName) {
  return `https://${config.RestAPIDomain}/${config.APIVersion}/${serviceName}/${commandName}?sdkappid=${config.SDKAppID}&identifier=administrator&usersig=${generateAdminSig()}&random=${Math.floor(Math.random() * 4294967296)}&contenttype=json`;
}

/**
 * 调用腾讯云 IM REST API
 * 
 * @param {string} serviceName - 服务名称
 * @param {string} commandName - 命令名称
 * @param {object} requestData - 请求数据
 * @returns {Promise<object>} API 响应
 */
async function callTencentIMAPI(serviceName, commandName, requestData = {}) {
  const https = require('https');
  
  return new Promise((resolve, reject) => {
    const url = buildApiUrl(serviceName, commandName);
    const postData = JSON.stringify(requestData);
    
    const options = {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(postData)
      }
    };

    const req = https.request(url, options, (res) => {
      let data = '';
      res.on('data', (chunk) => { data += chunk; });
      res.on('end', () => {
        try {
          const result = JSON.parse(data);
          if (result.ActionStatus === 'OK') {
            resolve(result);
          } else {
            reject(new Error(`腾讯云 IM API 错误：${result.ErrorInfo} (错误码：${result.ErrorCode})`));
          }
        } catch (err) {
          reject(new Error(`解析响应失败：${err.message}`));
        }
      });
    });

    req.on('error', (err) => {
      reject(new Error(`请求失败：${err.message}`));
    });

    req.write(postData);
    req.end();
  });
}

// ============ API 路由 ============

/**
 * POST /api/chat/getsig
 * 获取用户签名（UserSig）
 * 
 * 请求体：
 * {
 *   "userId": "用户 ID"
 * }
 * 
 * 响应：
 * {
 *   "userId": "用户 ID",
 *   "userSig": "用户签名",
 *   "sdkAppId": "SDKAppID"
 * }
 */
router.post('/getsig', (req, res) => {
  try {
    const { userId } = req.body;
    
    if (!userId) {
      return res.status(400).json({ error: 'userId 必填' });
    }

    const userSig = generateUserSig(userId);
    
    res.json({
      userId,
      userSig,
      sdkAppId: config.SDKAppID
    });
  } catch (err) {
    console.error('生成 UserSig 失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/chat/creategroup
 * 创建群聊
 * 
 * 请求体：
 * {
 *   "ownerId": "群主 ID",
 *   "name": "群名称",
 *   "type": "群类型", // Public: 公开群，Private: 私有群，ChatRoom: 聊天室，AVChatRoom: 音视频聊天室
 *   "introduction": "群简介",
 *   "memberIds": ["成员 ID 列表"]
 * }
 * 
 * 响应：
 * {
 *   "groupId": "群 ID",
 *   "name": "群名称"
 * }
 */
router.post('/creategroup', async (req, res) => {
  try {
    const { ownerId, name, type = 'Private', introduction = '', memberIds = [] } = req.body;
    
    if (!ownerId || !name) {
      return res.status(400).json({ error: 'ownerId 和 name 必填' });
    }

    // 调用腾讯云 IM 创建群组 API
    const result = await callTencentIMAPI('group_open_http_svc', 'create_group', {
      Owner_Account: ownerId,
      Type: type,
      Name: name,
      Introduction: introduction,
      Member_Account: memberIds
    });

    res.json({
      groupId: result.GroupId,
      name,
      type,
      ownerId
    });
  } catch (err) {
    console.error('创建群聊失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/chat/sendmsg
 * 发送消息
 * 
 * 请求体：
 * {
 *   "groupId": "群 ID",
 *   "senderId": "发送者 ID",
 *   "text": "消息文本",
 *   "type": "消息类型" // Text: 文本，Image: 图片，Voice: 语音，Video: 视频，File: 文件
 * }
 * 
 * 响应：
 * {
 *   "msgId": "消息 ID",
 *   "timestamp": "发送时间戳"
 * }
 */
router.post('/sendmsg', async (req, res) => {
  try {
    const { groupId, senderId, text, type = 'Text' } = req.body;
    
    if (!groupId || !senderId || !text) {
      return res.status(400).json({ error: 'groupId、senderId 和 text 必填' });
    }

    // 构造消息体
    let msgBody;
    if (type === 'Text') {
      msgBody = [{
        MsgType: 'TIMTextElem',
        MsgContent: {
          Text: text
        }
      }];
    } else {
      // 其他类型消息需要根据具体格式构造
      msgBody = [{
        MsgType: 'TIMTextElem',
        MsgContent: {
          Text: `[${type} 类型消息] ${text}`
        }
      }];
    }

    // 调用腾讯云 IM 发送群消息 API
    const result = await callTencentIMAPI('openim', 'send_group_msg', {
      GroupId: groupId,
      From_Account: senderId,
      Random: Math.floor(Math.random() * 4294967296),
      MsgBody: msgBody
    });

    res.json({
      msgId: result.MsgId,
      timestamp: result.SendTime,
      groupId,
      senderId
    });
  } catch (err) {
    console.error('发送消息失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/chat/history
 * 获取历史消息
 * 
 * 查询参数：
 * - groupId: 群 ID
 * - lastMsgTime: 最后一条消息时间（可选，用于分页）
 * - count: 获取数量（可选，默认 20）
 * 
 * 响应：
 * {
 *   "messages": [
 *     {
 *       "msgId": "消息 ID",
 *       "senderId": "发送者 ID",
 *       "content": "消息内容",
 *       "type": "消息类型",
 *       "timestamp": "发送时间"
 *     }
 *   ]
 * }
 */
router.get('/history', async (req, res) => {
  try {
    const { groupId, lastMsgTime, count = 20 } = req.query;
    
    if (!groupId) {
      return res.status(400).json({ error: 'groupId 必填' });
    }

    // 调用腾讯云 IM 获取群消息 API
    const result = await callTencentIMAPI('openim', 'group_get_msg', {
      GroupId: groupId,
      LastMsgTime: parseInt(lastMsgTime) || 0,
      MsgCnt: parseInt(count)
    });

    // 格式化消息列表
    const messages = (result.MsgList || []).map(msg => ({
      msgId: msg.MsgId,
      senderId: msg.Sender_Account,
      content: msg.MsgBody?.[0]?.MsgContent?.Text || '',
      type: msg.MsgBody?.[0]?.MsgType || 'Text',
      timestamp: msg.MsgTime
    }));

    res.json({
      groupId,
      messages,
      hasMore: messages.length === parseInt(count)
    });
  } catch (err) {
    console.error('获取历史消息失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/chat/recall
 * 撤回消息
 * 
 * 请求体：
 * {
 *   "groupId": "群 ID",
 *   "msgId": "消息 ID",
 *   "operatorId": "操作者 ID"
 * }
 * 
 * 响应：
 * {
 *   "success": true,
 *   "msgId": "消息 ID"
 * }
 */
router.post('/recall', async (req, res) => {
  try {
    const { groupId, msgId, operatorId } = req.body;
    
    if (!groupId || !msgId || !operatorId) {
      return res.status(400).json({ error: 'groupId、msgId 和 operatorId 必填' });
    }

    // 调用腾讯云 IM 撤回消息 API
    await callTencentIMAPI('openim', 'admin_recall_group_msg', {
      GroupId: groupId,
      MsgId: msgId,
      Operator_Account: operatorId
    });

    res.json({
      success: true,
      msgId,
      groupId
    });
  } catch (err) {
    console.error('撤回消息失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/chat/delete
 * 删除消息（管理员操作）
 * 
 * 请求体：
 * {
 *   "groupId": "群 ID",
 *   "msgId": "消息 ID",
 *   "operatorId": "操作者 ID"
 * }
 */
router.post('/delete', async (req, res) => {
  try {
    const { groupId, msgId, operatorId } = req.body;
    
    if (!groupId || !msgId || !operatorId) {
      return res.status(400).json({ error: 'groupId、msgId 和 operatorId 必填' });
    }

    // 调用腾讯云 IM 删除消息 API
    await callTencentIMAPI('openim', 'admin_delete_group_msg', {
      GroupId: groupId,
      MsgIdList: [msgId],
      Operator_Account: operatorId
    });

    res.json({
      success: true,
      msgId,
      groupId
    });
  } catch (err) {
    console.error('删除消息失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/chat/edit
 * 编辑消息
 * 
 * 请求体：
 * {
 *   "groupId": "群 ID",
 *   "msgId": "消息 ID",
 *   "senderId": "发送者 ID",
 *   "newText": "新消息内容"
 * }
 */
router.post('/edit', async (req, res) => {
  try {
    const { groupId, msgId, senderId, newText } = req.body;
    
    if (!groupId || !msgId || !senderId || !newText) {
      return res.status(400).json({ error: 'groupId、msgId、senderId 和 newText 必填' });
    }

    // 构造新消息体
    const newMsgBody = [{
      MsgType: 'TIMTextElem',
      MsgContent: {
        Text: newText
      }
    }];

    // 调用腾讯云 IM 修改群消息 API
    await callTencentIMAPI('openim', 'modify_group_msg', {
      GroupId: groupId,
      MsgId: msgId,
      Sender_Account: senderId,
      MsgBody: newMsgBody
    });

    res.json({
      success: true,
      msgId,
      groupId,
      newText
    });
  } catch (err) {
    console.error('编辑消息失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/chat/addmembers
 * 添加群成员
 * 
 * 请求体：
 * {
 *   "groupId": "群 ID",
 *   "memberIds": ["成员 ID 列表"],
 *   "operatorId": "操作者 ID"
 * }
 */
router.post('/addmembers', async (req, res) => {
  try {
    const { groupId, memberIds = [], operatorId } = req.body;
    
    if (!groupId || !operatorId || memberIds.length === 0) {
      return res.status(400).json({ error: 'groupId、operatorId 和 memberIds 必填' });
    }

    // 调用腾讯云 IM 添加群成员 API
    await callTencentIMAPI('group_open_http_svc', 'add_group_member', {
      GroupId: groupId,
      Member_Account: memberIds,
      Operator_Account: operatorId
    });

    res.json({
      success: true,
      groupId,
      addedMembers: memberIds
    });
  } catch (err) {
    console.error('添加群成员失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/chat/removemembers
 * 移除群成员
 * 
 * 请求体：
 * {
 *   "groupId": "群 ID",
 *   "memberIds": ["成员 ID 列表"],
 *   "operatorId": "操作者 ID"
 * }
 */
router.post('/removemembers', async (req, res) => {
  try {
    const { groupId, memberIds = [], operatorId } = req.body;
    
    if (!groupId || !operatorId || memberIds.length === 0) {
      return res.status(400).json({ error: 'groupId、operatorId 和 memberIds 必填' });
    }

    // 调用腾讯云 IM 移除群成员 API
    await callTencentIMAPI('group_open_http_svc', 'delete_group_member', {
      GroupId: groupId,
      Member_Account: memberIds,
      Operator_Account: operatorId
    });

    res.json({
      success: true,
      groupId,
      removedMembers: memberIds
    });
  } catch (err) {
    console.error('移除群成员失败:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/chat/groupinfo
 * 获取群信息
 * 
 * 查询参数：
 * - groupId: 群 ID
 */
router.get('/groupinfo', async (req, res) => {
  try {
    const { groupId } = req.query;
    
    if (!groupId) {
      return res.status(400).json({ error: 'groupId 必填' });
    }

    // 调用腾讯云 IM 获取群信息 API
    const result = await callTencentIMAPI('group_open_http_svc', 'get_group_info', {
      GroupIdList: [groupId]
    });

    const groupInfo = result.GroupInfo?.[0] || {};

    res.json({
      groupId,
      name: groupInfo.Name,
      type: groupInfo.Type,
      ownerId: groupInfo.Owner_Account,
      memberCount: groupInfo.MemberNum,
      introduction: groupInfo.Introduction,
      createTime: groupInfo.CreateTime
    });
  } catch (err) {
    console.error('获取群信息失败:', err);
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
