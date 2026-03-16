/**
 * 搜索 API
 * 功能：全局搜索用户、活动、照片
 */

const express = require('express');

const router = express.Router();

/**
 * 全局搜索
 * GET /api/search
 */
router.get('/', (req, res) => {
  const { q, type = 'all', user_id, limit = 20 } = req.query;
  
  if (!q || q.trim().length === 0) {
    return res.status(400).json({ error: 'query required' });
  }
  
  const db = req.app.get('db');
  const searchQuery = `%${q.trim()}%`;
  
  const results = {
    query: q,
    users: [],
    activities: [],
    photos: []
  };
  
  // 搜索用户
  if (type === 'all' || type === 'users') {
    results.users = db.prepare(`
      SELECT id, username, avatar_url, created_at,
             'user' as type
      FROM users
      WHERE username LIKE ? AND id != ?
      LIMIT ?
    `).all(searchQuery, user_id || '', parseInt(limit));
  }
  
  // 搜索活动
  if (type === 'all' || type === 'activities') {
    results.activities = db.prepare(`
      SELECT a.id, a.title, a.description, a.location, a.start_time, a.end_time,
             a.created_at, a.status, u.username as creator_name,
             COUNT(am.user_id) as member_count,
             'activity' as type
      FROM activities a
      JOIN users u ON a.creator_id = u.id
      LEFT JOIN activity_members am ON a.id = am.activity_id
      WHERE (a.title LIKE ? OR a.description LIKE ? OR a.location LIKE ?)
        AND a.status = 'active'
      GROUP BY a.id
      ORDER BY a.created_at DESC
      LIMIT ?
    `).all(searchQuery, searchQuery, searchQuery, parseInt(limit));
  }
  
  // 搜索照片（按 caption）
  if (type === 'all' || type === 'photos') {
    results.photos = db.prepare(`
      SELECT p.id, p.file_path, p.thumbnail_path, p.caption, p.uploaded_at,
             u.username, u.avatar_url,
             'photo' as type
      FROM photos p
      JOIN users u ON p.user_id = u.id
      WHERE p.caption LIKE ?
      ORDER BY p.uploaded_at DESC
      LIMIT ?
    `).all(searchQuery, parseInt(limit));
  }
  
  res.json(results);
});

/**
 * 搜索建议/自动补全
 * GET /api/search/suggest
 */
router.get('/suggest', (req, res) => {
  const { q } = req.query;
  
  if (!q || q.trim().length < 2) {
    return res.status(400).json({ error: 'query too short' });
  }
  
  const db = req.app.get('db');
  const searchQuery = `${q.trim()}%`;
  
  // 获取用户名建议
  const userSuggestions = db.prepare(`
    SELECT username as text, 'user' as type
    FROM users
    WHERE username LIKE ?
    LIMIT 5
  `).all(searchQuery);
  
  // 获取活动标题建议
  const activitySuggestions = db.prepare(`
    SELECT title as text, 'activity' as type
    FROM activities
    WHERE title LIKE ? AND status = 'active'
    LIMIT 5
  `).all(searchQuery);
  
  const suggestions = [...userSuggestions, ...activitySuggestions].slice(0, 10);
  
  res.json(suggestions);
});

/**
 * 保存搜索历史
 * POST /api/search/history
 */
router.post('/history', (req, res) => {
  const { user_id, query } = req.body;
  
  if (!user_id || !query) {
    return res.status(400).json({ error: 'user_id and query required' });
  }
  
  const db = req.app.get('db');
  const now = new Date().toISOString();
  
  db.prepare(`
    INSERT INTO search_history (user_id, query, searched_at)
    VALUES (?, ?, ?)
    ON CONFLICT(user_id, query) DO UPDATE SET searched_at = ?, count = count + 1
  `).run(user_id, query, now, now);
  
  res.json({ success: true });
});

/**
 * 获取搜索历史
 * GET /api/search/history
 */
router.get('/history', (req, res) => {
  const { user_id, limit = 10 } = req.query;
  
  if (!user_id) {
    return res.status(400).json({ error: 'user_id required' });
  }
  
  const db = req.app.get('db');
  const history = db.prepare(`
    SELECT query, count, searched_at
    FROM search_history
    WHERE user_id = ?
    ORDER BY searched_at DESC
    LIMIT ?
  `).all(user_id, parseInt(limit));
  
  res.json(history);
});

/**
 * 清除搜索历史
 * DELETE /api/search/history
 */
router.delete('/history', (req, res) => {
  const { user_id } = req.query;
  
  if (!user_id) {
    return res.status(400).json({ error: 'user_id required' });
  }
  
  const db = req.app.get('db');
  db.prepare('DELETE FROM search_history WHERE user_id = ?').run(user_id);
  
  res.json({ success: true });
});

module.exports = router;
