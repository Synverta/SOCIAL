/**
 * 推荐系统 API
 * 功能：个性化活动推荐、用户推荐
 */

const express = require('express');

const router = express.Router();

/**
 * 获取个性化推荐
 * GET /api/recommend
 */
router.get('/', (req, res) => {
  const { user_id, limit = 20 } = req.query;
  
  if (!user_id) {
    return res.status(400).json({ error: 'user_id required' });
  }
  
  const db = req.app.get('db');
  
  // 获取用户参与过的活动
  const userActivities = db.prepare(`
    SELECT a.id, a.title, a.description, a.location
    FROM activities a
    JOIN activity_members am ON a.id = am.activity_id
    WHERE am.user_id = ?
  `).all(user_id);
  
  // 获取用户的兴趣标签（从活动标题/描述提取关键词）
  const interestKeywords = new Set();
  userActivities.forEach(a => {
    [a.title, a.description, a.location].forEach(text => {
      if (text) {
        text.split(/[\s,，.]+/).forEach(word => {
          if (word.length > 1) interestKeywords.add(word);
        });
      }
    });
  });
  
  // 基于兴趣推荐活动
  let recommendedActivities = [];
  if (interestKeywords.size > 0) {
    const keywordPatterns = Array.from(interestKeywords).slice(0, 10).map(k => `%${k}%`);
    const placeholders = keywordPatterns.map(() => '(title LIKE ? OR description LIKE ? OR location LIKE ?)').join(' OR ');
    
    recommendedActivities = db.prepare(`
      SELECT a.*, u.username as creator_name,
             COUNT(am.user_id) as member_count,
             'interest' as reason
      FROM activities a
      JOIN users u ON a.creator_id = u.id
      LEFT JOIN activity_members am ON a.id = am.activity_id
      WHERE a.status = 'active'
        AND a.id NOT IN (
          SELECT activity_id FROM activity_members WHERE user_id = ?
        )
        AND (${placeholders})
      GROUP BY a.id
      ORDER BY member_count DESC
      LIMIT ?
    `).all(user_id, ...keywordPatterns.flatMap(k => [k, k, k]), parseInt(limit));
  }
  
  // 如果兴趣推荐不足，补充热门活动
  if (recommendedActivities.length < limit) {
    const remaining = parseInt(limit) - recommendedActivities.length;
    const hotActivities = db.prepare(`
      SELECT a.*, u.username as creator_name,
             COUNT(am.user_id) as member_count,
             'popular' as reason
      FROM activities a
      JOIN users u ON a.creator_id = u.id
      LEFT JOIN activity_members am ON a.id = am.activity_id
      WHERE a.status = 'active'
        AND a.id NOT IN (
          SELECT activity_id FROM activity_members WHERE user_id = ?
        )
      GROUP BY a.id
      ORDER BY member_count DESC
      LIMIT ?
    `).all(user_id, remaining);
    
    recommendedActivities = [...recommendedActivities, ...hotActivities];
  }
  
  // 推荐可能认识的人（好友的好友）
  const recommendedUsers = db.prepare(`
    SELECT DISTINCT u.id, u.username, u.avatar_url,
           COUNT(DISTINCT f2.friend_id) as mutual_friends,
           'mutual_friends' as reason
    FROM friends f1
    JOIN friends f2 ON f1.friend_id = f2.user_id OR f1.friend_id = f2.friend_id
    JOIN users u ON (f2.friend_id = u.id OR f2.user_id = u.id) AND u.id != ?
    WHERE (f1.user_id = ? OR f1.friend_id = ?)
      AND f1.status = 'accepted'
      AND f2.status = 'accepted'
      AND u.id NOT IN (
        SELECT friend_id FROM friends WHERE user_id = ? AND status = 'accepted'
        UNION
        SELECT user_id FROM friends WHERE friend_id = ? AND status = 'accepted'
      )
    GROUP BY u.id
    ORDER BY mutual_friends DESC
    LIMIT 10
  `).all(user_id, user_id, user_id, user_id, user_id);
  
  res.json({
    activities: recommendedActivities.slice(0, limit),
    users: recommendedUsers
  });
});

/**
 * 获取相关推荐（基于当前活动）
 * GET /api/recommend/related/:activity_id
 */
router.get('/related/:activity_id', (req, res) => {
  const { activity_id } = req.params;
  const { limit = 10 } = req.query;
  
  const db = req.app.get('db');
  
  const activity = db.prepare('SELECT * FROM activities WHERE id = ?').get(activity_id);
  if (!activity) {
    return res.status(404).json({ error: 'Activity not found' });
  }
  
  // 基于位置和标题相似度推荐
  const related = db.prepare(`
    SELECT a.*, u.username as creator_name,
           COUNT(am.user_id) as member_count
    FROM activities a
    JOIN users u ON a.creator_id = u.id
    LEFT JOIN activity_members am ON a.id = am.activity_id
    WHERE a.status = 'active'
      AND a.id != ?
      AND (
        (a.location IS NOT NULL AND a.location = ?)
        OR (a.title LIKE ?)
      )
    GROUP BY a.id
    ORDER BY member_count DESC, a.created_at DESC
    LIMIT ?
  `).all(activity_id, activity.location, `%${activity.title.split(' ')[0]}%`, parseInt(limit));
  
  res.json(related);
});

/**
 * 获取每日推荐
 * GET /api/recommend/daily
 */
router.get('/daily', (req, res) => {
  const { user_id } = req.query;
  
  if (!user_id) {
    return res.status(400).json({ error: 'user_id required' });
  }
  
  const db = req.app.get('db');
  const today = new Date().toDateString();
  
  // 检查是否已获取今日推荐
  const cached = db.prepare(`
    SELECT * FROM daily_recommendations
    WHERE user_id = ? AND date(created_at) = date(?)
  `).get(user_id, today);
  
  if (cached) {
    return res.json(JSON.parse(cached.data));
  }
  
  // 生成新的每日推荐
  const activities = db.prepare(`
    SELECT a.*, u.username as creator_name
    FROM activities a
    JOIN users u ON a.creator_id = u.id
    WHERE a.status = 'active'
    ORDER BY RANDOM()
    LIMIT 5
  `).all();
  
  const data = { date: today, activities };
  
  // 缓存推荐
  db.prepare(`
    INSERT INTO daily_recommendations (user_id, data, created_at)
    VALUES (?, ?, ?)
    ON CONFLICT(user_id) DO UPDATE SET data = ?, created_at = ?
  `).run(user_id, JSON.stringify(data), new Date().toISOString(), JSON.stringify(data), new Date().toISOString());
  
  res.json(data);
});

module.exports = router;
