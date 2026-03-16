/**
 * 发现页 API
 * 功能：推荐活动、热门用户、 trending 内容
 */

const express = require('express');

const router = express.Router();

/**
 * 获取发现页内容
 * GET /api/discover
 */
router.get('/', (req, res) => {
  const { user_id, limit = 20, offset = 0 } = req.query;
  const db = req.app.get('db');
  
  // 热门活动（按参与人数排序）
  const hotActivities = db.prepare(`
    SELECT a.*, COUNT(am.user_id) as member_count,
           (SELECT COUNT(*) FROM photos WHERE activity_id = a.id) as photo_count
    FROM activities a
    LEFT JOIN activity_members am ON a.id = am.activity_id
    WHERE a.status = 'active'
    GROUP BY a.id
    ORDER BY member_count DESC, a.created_at DESC
    LIMIT ? OFFSET ?
  `).all(parseInt(limit), parseInt(offset));
  
  // 推荐用户（活跃用户）
  const recommendedUsers = db.prepare(`
    SELECT u.id, u.username, u.avatar_url, u.created_at,
           COUNT(DISTINCT a.id) as activity_count,
           COUNT(DISTINCT p.id) as photo_count
    FROM users u
    LEFT JOIN activity_members am ON u.id = am.user_id
    LEFT JOIN activities a ON am.activity_id = a.id
    LEFT JOIN photos p ON u.id = p.user_id
    WHERE u.id != ?
    GROUP BY u.id
    ORDER BY activity_count DESC, photo_count DESC
    LIMIT 10
  `).all(user_id || '');
  
  // 最新活动
  const newActivities = db.prepare(`
    SELECT a.*, u.username as creator_name
    FROM activities a
    JOIN users u ON a.creator_id = u.id
    WHERE a.status = 'active'
    ORDER BY a.created_at DESC
    LIMIT 10
  `).all();
  
  res.json({
    hotActivities,
    recommendedUsers,
    newActivities,
    hasMore: hotActivities.length === parseInt(limit)
  });
});

/**
 * 获取热门话题/标签
 * GET /api/discover/trending
 */
router.get('/trending', (req, res) => {
  const db = req.app.get('db');
  
  // 从活动标题和描述中提取热门标签（简化版）
  const activities = db.prepare(`
    SELECT title, description, location
    FROM activities
    WHERE status = 'active'
    ORDER BY created_at DESC
    LIMIT 100
  `).all();
  
  // 简单的词频统计
  const wordCount = {};
  activities.forEach(a => {
    const texts = [a.title, a.description, a.location].filter(t => t);
    texts.forEach(text => {
      const words = text.split(/[\s,，.]+/).filter(w => w.length > 1);
      words.forEach(word => {
        wordCount[word] = (wordCount[word] || 0) + 1;
      });
    });
  });
  
  const trending = Object.entries(wordCount)
    .sort((a, b) => b[1] - a[1])
    .slice(0, 20)
    .map(([word, count]) => ({ word, count }));
  
  res.json(trending);
});

/**
 * 获取附近的活动（基于位置）
 * GET /api/discover/nearby
 */
router.get('/nearby', (req, res) => {
  const { lat, lng, radius = 10000, user_id } = req.query;
  
  if (!lat || !lng) {
    return res.status(400).json({ error: 'lat and lng required' });
  }
  
  const db = req.app.get('db');
  
  // 简化版：按 location 文本匹配（实际应使用地理空间查询）
  const activities = db.prepare(`
    SELECT a.*, u.username as creator_name,
           COUNT(am.user_id) as member_count
    FROM activities a
    JOIN users u ON a.creator_id = u.id
    LEFT JOIN activity_members am ON a.id = am.activity_id
    WHERE a.status = 'active' AND a.location IS NOT NULL
    GROUP BY a.id
    ORDER BY a.created_at DESC
    LIMIT 20
  `).all();
  
  res.json(activities);
});

/**
 * 获取分类活动
 * GET /api/discover/categories
 */
router.get('/categories', (req, res) => {
  const db = req.app.get('db');
  
  const categories = [
    { id: 'sports', name: '运动健身', icon: '⚽' },
    { id: 'food', name: '美食聚会', icon: '🍜' },
    { id: 'travel', name: '旅行户外', icon: '✈️' },
    { id: 'culture', name: '文化艺术', icon: '🎨' },
    { id: 'tech', name: '科技交流', icon: '💻' },
    { id: 'social', name: '社交派对', icon: '🎉' }
  ];
  
  // 统计每个分类的活动数
  categories.forEach(cat => {
    const count = db.prepare(`
      SELECT COUNT(*) as count FROM activities
      WHERE status = 'active' AND (
        title LIKE ? OR description LIKE ?
      )
    `).get(`%${cat.name}%`, `%${cat.name}%`).count;
    cat.count = count;
  });
  
  res.json(categories);
});

module.exports = router;
