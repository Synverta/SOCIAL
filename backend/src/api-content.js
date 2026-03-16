/**
 * 内容沉淀模块 API
 * 功能：活动回顾、精华消息、照片墙、数据统计
 */

const express = require('express');
const router = express.Router();

/**
 * GET /api/content/timeline
 * 获取活动时间线 - 按时间顺序展示历史活动
 */
router.get('/timeline', (req, res) => {
  const db = req.app.get('db');
  
  const timeline = db.prepare(`
    SELECT 
      a.*,
      COUNT(DISTINCT am.user_id) as participant_count,
      COUNT(DISTINCT m.id) as message_count,
      COUNT(DISTINCT p.id) as photo_count
    FROM activities a
    LEFT JOIN activity_members am ON a.id = am.activity_id
    LEFT JOIN messages m ON a.id = m.activity_id
    LEFT JOIN photos p ON a.id = p.activity_id
    GROUP BY a.id
    ORDER BY a.created_at DESC
  `).all();
  
  res.json(timeline);
});

/**
 * GET /api/content/highlights
 * 获取精华消息列表
 */
router.get('/highlights', (req, res) => {
  const db = req.app.get('db');
  
  const highlights = db.prepare(`
    SELECT 
      h.*,
      m.content,
      m.message_type,
      m.created_at,
      u.username,
      u.avatar_url,
      a.title as activity_title
    FROM highlights h
    JOIN messages m ON h.message_id = m.id
    JOIN users u ON h.user_id = u.id
    JOIN activities a ON h.activity_id = a.id
    ORDER BY h.created_at DESC
    LIMIT 50
  `).all();
  
  res.json(highlights);
});

/**
 * POST /api/content/highlight
 * 标记精华消息
 * Body: { message_id, activity_id, user_id, reason }
 */
router.post('/highlight', (req, res) => {
  const db = req.app.get('db');
  const { message_id, activity_id, user_id, reason } = req.body;
  
  if (!message_id || !activity_id || !user_id) {
    return res.status(400).json({ error: '缺少必要参数' });
  }
  
  const id = `hl_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
  
  try {
    db.prepare(`
      INSERT INTO highlights (id, message_id, activity_id, user_id, reason)
      VALUES (?, ?, ?, ?, ?)
    `).run(id, message_id, activity_id, user_id, reason || null);
    
    res.json({ 
      success: true, 
      id,
      message: '消息已标记为精华'
    });
  } catch (err) {
    console.error('标记精华失败:', err);
    res.status(500).json({ error: '标记失败' });
  }
});

/**
 * GET /api/content/gallery/:activityId
 * 获取活动照片墙
 */
router.get('/gallery/:activityId', (req, res) => {
  const db = req.app.get('db');
  const { activityId } = req.params;
  
  const gallery = db.prepare(`
    SELECT 
      p.*,
      u.username,
      u.avatar_url
    FROM photos p
    JOIN users u ON p.user_id = u.id
    WHERE p.activity_id = ?
    ORDER BY p.uploaded_at DESC
  `).all(activityId);
  
  res.json(gallery);
});

/**
 * GET /api/content/stats
 * 获取统计数据 - 用户参与度、活跃度统计
 */
router.get('/stats', (req, res) => {
  const db = req.app.get('db');
  
  // 总体统计
  const overallStats = db.prepare(`
    SELECT 
      (SELECT COUNT(*) FROM activities) as total_activities,
      (SELECT COUNT(*) FROM users) as total_users,
      (SELECT COUNT(*) FROM messages) as total_messages,
      (SELECT COUNT(*) FROM photos) as total_photos,
      (SELECT COUNT(*) FROM highlights) as total_highlights
  `).get();
  
  // 用户活跃度排行（按消息数）
  const userActivityRanking = db.prepare(`
    SELECT 
      u.id,
      u.username,
      u.avatar_url,
      COUNT(DISTINCT m.id) as message_count,
      COUNT(DISTINCT p.id) as photo_count,
      COUNT(DISTINCT am.activity_id) as activity_count
    FROM users u
    LEFT JOIN messages m ON u.id = m.user_id
    LEFT JOIN photos p ON u.id = p.user_id
    LEFT JOIN activity_members am ON u.id = am.user_id
    GROUP BY u.id
    ORDER BY message_count DESC
    LIMIT 10
  `).all();
  
  // 活动参与度排行
  const activityParticipationRanking = db.prepare(`
    SELECT 
      a.id,
      a.title,
      a.created_at,
      COUNT(DISTINCT am.user_id) as participant_count,
      COUNT(DISTINCT m.id) as message_count,
      COUNT(DISTINCT p.id) as photo_count
    FROM activities a
    LEFT JOIN activity_members am ON a.id = am.activity_id
    LEFT JOIN messages m ON a.id = m.activity_id
    LEFT JOIN photos p ON a.id = p.activity_id
    GROUP BY a.id
    ORDER BY participant_count DESC
    LIMIT 10
  `).all();
  
  // 精华消息统计
  const highlightsStats = db.prepare(`
    SELECT 
      u.username,
      COUNT(h.id) as highlight_count
    FROM highlights h
    JOIN users u ON h.user_id = u.id
    GROUP BY u.id
    ORDER BY highlight_count DESC
    LIMIT 5
  `).all();
  
  res.json({
    overall: overallStats,
    user_ranking: userActivityRanking,
    activity_ranking: activityParticipationRanking,
    highlights_by_user: highlightsStats
  });
});

module.exports = router;
