/**
 * 好友系统 API
 * 功能：好友添加、删除、列表、请求管理
 */

const express = require('express');
const { v4: uuidv4 } = require('uuid');

const router = express.Router();

/**
 * 获取好友列表
 * GET /api/friends
 */
router.get('/', (req, res) => {
  const { user_id } = req.query;
  if (!user_id) {
    return res.status(400).json({ error: 'user_id required' });
  }
  
  const db = req.app.get('db');
  const friends = db.prepare(`
    SELECT u.*, f.friend_since, f.remark
    FROM friends f
    JOIN users u ON (
      (f.user_id = ? AND f.friend_id = u.id) OR
      (f.friend_id = ? AND f.user_id = u.id)
    )
    WHERE f.status = 'accepted'
    ORDER BY f.friend_since DESC
  `).all(user_id, user_id);
  
  res.json(friends);
});

/**
 * 发送好友请求
 * POST /api/friends/request
 */
router.post('/request', (req, res) => {
  const { user_id, friend_id, message } = req.body;
  
  if (!user_id || !friend_id) {
    return res.status(400).json({ error: 'user_id and friend_id required' });
  }
  
  const db = req.app.get('db');
  
  // 检查是否已是好友
  const existing = db.prepare(`
    SELECT * FROM friends 
    WHERE (user_id = ? AND friend_id = ?) OR (user_id = ? AND friend_id = ?)
  `).get(user_id, friend_id, friend_id, user_id);
  
  if (existing) {
    if (existing.status === 'accepted') {
      return res.status(400).json({ error: 'Already friends' });
    }
    if (existing.status === 'pending' && existing.from_id === user_id) {
      return res.status(400).json({ error: 'Request already sent' });
    }
  }
  
  const id = uuidv4();
  const now = new Date().toISOString();
  
  if (existing && existing.status === 'pending') {
    // 更新现有请求
    db.prepare(`
      UPDATE friends SET status = 'pending', from_id = ?, message = ?, created_at = ?
      WHERE id = ?
    `).run(user_id, message || null, now, existing.id);
    res.json({ id: existing.id, status: 'pending' });
  } else {
    // 创建新请求
    db.prepare(`
      INSERT INTO friends (id, user_id, friend_id, from_id, status, message, created_at)
      VALUES (?, ?, ?, ?, 'pending', ?, ?)
    `).run(id, user_id, friend_id, user_id, message || null, now);
    res.json({ id, status: 'pending' });
  }
});

/**
 * 获取好友请求列表
 * GET /api/friends/requests
 */
router.get('/requests', (req, res) => {
  const { user_id } = req.query;
  if (!user_id) {
    return res.status(400).json({ error: 'user_id required' });
  }
  
  const db = req.app.get('db');
  const requests = db.prepare(`
    SELECT f.*, u.username, u.avatar_url
    FROM friends f
    JOIN users u ON f.user_id = u.id
    WHERE f.friend_id = ? AND f.status = 'pending'
    ORDER BY f.created_at DESC
  `).all(user_id);
  
  res.json(requests);
});

/**
 * 处理好友请求
 * POST /api/friends/request/:id/respond
 */
router.post('/request/:id/respond', (req, res) => {
  const { id } = req.params;
  const { user_id, accept } = req.body;
  
  const db = req.app.get('db');
  const request = db.prepare('SELECT * FROM friends WHERE id = ?').get(id);
  
  if (!request) {
    return res.status(404).json({ error: 'Request not found' });
  }
  
  if (request.friend_id !== user_id) {
    return res.status(403).json({ error: 'Unauthorized' });
  }
  
  const now = new Date().toISOString();
  
  if (accept) {
    db.prepare(`
      UPDATE friends SET status = 'accepted', friend_since = ?
      WHERE id = ?
    `).run(now, id);
    
    res.json({ status: 'accepted' });
  } else {
    db.prepare(`
      UPDATE friends SET status = 'rejected'
      WHERE id = ?
    `).run(id);
    
    res.json({ status: 'rejected' });
  }
});

/**
 * 删除好友
 * DELETE /api/friends/:friend_id
 */
router.delete('/:friend_id', (req, res) => {
  const { user_id } = req.query;
  const { friend_id } = req.params;
  
  if (!user_id) {
    return res.status(400).json({ error: 'user_id required' });
  }
  
  const db = req.app.get('db');
  db.prepare(`
    DELETE FROM friends
    WHERE (user_id = ? AND friend_id = ?) OR (user_id = ? AND friend_id = ?)
  `).run(user_id, friend_id, friend_id, user_id);
  
  res.json({ success: true });
});

/**
 * 设置好友备注
 * PUT /api/friends/:friend_id/remark
 */
router.put('/:friend_id/remark', (req, res) => {
  const { user_id } = req.query;
  const { friend_id } = req.params;
  const { remark } = req.body;
  
  const db = req.app.get('db');
  db.prepare(`
    UPDATE friends SET remark = ?
    WHERE user_id = ? AND friend_id = ?
  `).run(remark || null, user_id, friend_id);
  
  res.json({ success: true });
});

/**
 * 搜索用户
 * GET /api/friends/search
 */
router.get('/search', (req, res) => {
  const { q, user_id } = req.query;
  if (!q) {
    return res.status(400).json({ error: 'query required' });
  }
  
  const db = req.app.get('db');
  const users = db.prepare(`
    SELECT id, username, avatar_url, created_at
    FROM users
    WHERE username LIKE ? AND id != ?
    LIMIT 20
  `).all(`%${q}%`, user_id || '');
  
  res.json(users);
});

module.exports = router;
