/**
 * 三省六部 App - 后端 API 服务
 * 功能：活动管理、群聊 WebSocket、照片归档、好友、发现、搜索、推荐
 */

const express = require('express');
const { WebSocketServer } = require('ws');
const cors = require('cors');
const http = require('http');
const path = require('path');
const { v4: uuidv4 } = require('uuid');
const Database = require('better-sqlite3');
const multer = require('multer');

const app = express();
const server = http.createServer(app);
const wss = new WebSocketServer({ server, path: '/ws' });

// 中间件
app.use(cors());
app.use(express.json());
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));

// 存储 db 引用供其他模块使用
app.set('db', null);

// 数据库初始化
const db = new Database(path.join(__dirname, '../data/app.db'));
db.exec(`
  CREATE TABLE IF NOT EXISTS activities (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    creator_id TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    location TEXT,
    start_time DATETIME,
    end_time DATETIME,
    status TEXT DEFAULT 'active'
  );
  
  CREATE TABLE IF NOT EXISTS activity_members (
    activity_id TEXT,
    user_id TEXT,
    joined_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    role TEXT DEFAULT 'member',
    PRIMARY KEY (activity_id, user_id)
  );
  
  CREATE TABLE IF NOT EXISTS messages (
    id TEXT PRIMARY KEY,
    activity_id TEXT,
    user_id TEXT NOT NULL,
    content TEXT NOT NULL,
    message_type TEXT DEFAULT 'text',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
  );
  
  CREATE TABLE IF NOT EXISTS photos (
    id TEXT PRIMARY KEY,
    activity_id TEXT,
    user_id TEXT NOT NULL,
    file_path TEXT NOT NULL,
    thumbnail_path TEXT,
    caption TEXT,
    uploaded_at DATETIME DEFAULT CURRENT_TIMESTAMP
  );
  
  CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    username TEXT UNIQUE NOT NULL,
    password_hash TEXT,
    avatar_url TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
  );
  
  CREATE TABLE IF NOT EXISTS refresh_tokens (
    user_id TEXT NOT NULL,
    token TEXT PRIMARY KEY,
    expires_at DATETIME NOT NULL
  );
  
  -- 好友关系表
  CREATE TABLE IF NOT EXISTS friends (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    friend_id TEXT NOT NULL,
    from_id TEXT NOT NULL,
    status TEXT DEFAULT 'pending',
    remark TEXT,
    message TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    friend_since DATETIME,
    UNIQUE(user_id, friend_id)
  );
  
  -- 搜索历史表
  CREATE TABLE IF NOT EXISTS search_history (
    user_id TEXT NOT NULL,
    query TEXT NOT NULL,
    count INTEGER DEFAULT 1,
    searched_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, query)
  );
  
  -- 每日推荐缓存表
  CREATE TABLE IF NOT EXISTS daily_recommendations (
    user_id TEXT PRIMARY KEY,
    data TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
  );
  
  -- 精华消息表
  CREATE TABLE IF NOT EXISTS highlights (
    id TEXT PRIMARY KEY,
    message_id TEXT NOT NULL,
    activity_id TEXT NOT NULL,
    user_id TEXT NOT NULL,
    reason TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
  );
  
  -- 活动回顾表
  CREATE TABLE IF NOT EXISTS activity_summaries (
    activity_id TEXT PRIMARY KEY,
    summary TEXT,
    participant_count INTEGER,
    message_count INTEGER,
    photo_count INTEGER,
    generated_at DATETIME DEFAULT CURRENT_TIMESTAMP
  );
`);

// 文件上传配置
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    const uploadDir = path.join(__dirname, '../uploads/photos');
    require('fs').mkdirSync(uploadDir, { recursive: true });
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    const uniqueName = `${uuidv4()}${path.extname(file.originalname)}`;
    cb(null, uniqueName);
  }
});
const upload = multer({ storage, limits: { fileSize: 10 * 1024 * 1024 } });

// ============ REST API ============

// 健康检查
app.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// 创建用户
app.post('/api/users', (req, res) => {
  const { username, avatar_url } = req.body;
  const id = uuidv4();
  try {
    db.prepare('INSERT INTO users (id, username, avatar_url) VALUES (?, ?, ?)').run(id, username, avatar_url || null);
    res.json({ id, username, avatar_url });
  } catch (err) {
    res.status(400).json({ error: 'Username already exists' });
  }
});

// 创建活动
app.post('/api/activities', (req, res) => {
  const { title, description, creator_id, location, start_time, end_time } = req.body;
  const id = uuidv4();
  db.prepare(`
    INSERT INTO activities (id, title, description, creator_id, location, start_time, end_time)
    VALUES (?, ?, ?, ?, ?, ?, ?)
  `).run(id, title, description, creator_id, location, start_time, end_time);
  
  // 创建者自动加入
  db.prepare('INSERT INTO activity_members (activity_id, user_id, role) VALUES (?, ?, ?)').run(id, creator_id, 'admin');
  
  res.json({ id, title, creator_id });
});

// 获取活动列表
app.get('/api/activities', (req, res) => {
  const activities = db.prepare('SELECT * FROM activities WHERE status = ? ORDER BY created_at DESC').all('active');
  res.json(activities);
});

// 获取活动详情
app.get('/api/activities/:id', (req, res) => {
  const activity = db.prepare('SELECT * FROM activities WHERE id = ?').get(req.params.id);
  if (!activity) return res.status(404).json({ error: 'Activity not found' });
  
  const members = db.prepare('SELECT u.* FROM activity_members am JOIN users u ON am.user_id = u.id WHERE am.activity_id = ?').all(req.params.id);
  const messages = db.prepare('SELECT m.*, u.username FROM messages m JOIN users u ON m.user_id = u.id WHERE m.activity_id = ? ORDER BY m.created_at ASC LIMIT 50').all(req.params.id);
  const photos = db.prepare('SELECT p.*, u.username FROM photos p JOIN users u ON p.user_id = u.id WHERE p.activity_id = ? ORDER BY p.uploaded_at DESC').all(req.params.id);
  
  res.json({ ...activity, members, messages, photos });
});

// 加入活动
app.post('/api/activities/:id/join', (req, res) => {
  const { user_id } = req.body;
  try {
    db.prepare('INSERT INTO activity_members (activity_id, user_id) VALUES (?, ?)').run(req.params.id, user_id);
    res.json({ success: true });
  } catch (err) {
    res.status(400).json({ error: 'Already joined' });
  }
});

// 发送消息
app.post('/api/activities/:id/messages', (req, res) => {
  const { user_id, content, message_type = 'text' } = req.body;
  const id = uuidv4();
  db.prepare('INSERT INTO messages (id, activity_id, user_id, content, message_type) VALUES (?, ?, ?, ?, ?)').run(id, req.params.id, user_id, content, message_type);
  
  // 广播给 WebSocket 客户端
  broadcast({ type: 'message', activity_id: req.params.id, data: { id, user_id, content, message_type, created_at: new Date().toISOString() } });
  
  res.json({ id, created_at: new Date().toISOString() });
});

// 获取活动消息
app.get('/api/activities/:id/messages', (req, res) => {
  const messages = db.prepare(`
    SELECT m.*, u.username, u.avatar_url 
    FROM messages m 
    JOIN users u ON m.user_id = u.id 
    WHERE m.activity_id = ? 
    ORDER BY m.created_at ASC 
    LIMIT 100
  `).all(req.params.id);
  res.json(messages);
});

// 上传照片
app.post('/api/activities/:id/photos', upload.single('photo'), (req, res) => {
  const { user_id, caption } = req.body;
  const id = uuidv4();
  const file_path = `/uploads/photos/${req.file.filename}`;
  
  db.prepare('INSERT INTO photos (id, activity_id, user_id, file_path, caption) VALUES (?, ?, ?, ?, ?)').run(id, req.params.id, user_id, file_path, caption || null);
  
  // 广播照片上传事件
  broadcast({ type: 'photo', activity_id: req.params.id, data: { id, user_id, file_path, caption, uploaded_at: new Date().toISOString() } });
  
  res.json({ id, file_path });
});

// 获取活动照片
app.get('/api/activities/:id/photos', (req, res) => {
  const photos = db.prepare(`
    SELECT p.*, u.username, u.avatar_url 
    FROM photos p 
    JOIN users u ON p.user_id = u.id 
    WHERE p.activity_id = ? 
    ORDER BY p.uploaded_at DESC
  `).all(req.params.id);
  res.json(photos);
});

// ============ WebSocket 实时通信 ============

const clients = new Map(); // activity_id -> Set<WebSocket>

wss.on('connection', (ws) => {
  console.log('New WebSocket connection');
  
  ws.on('message', (data) => {
    try {
      const msg = JSON.parse(data);
      if (msg.type === 'join' && msg.activity_id) {
        // 加入活动聊天室
        if (!clients.has(msg.activity_id)) {
          clients.set(msg.activity_id, new Set());
        }
        clients.get(msg.activity_id).add(ws);
        ws.activityId = msg.activity_id;
        console.log(`User joined activity ${msg.activity_id}`);
      }
    } catch (err) {
      console.error('WebSocket message error:', err);
    }
  });
  
  ws.on('close', () => {
    if (ws.activityId && clients.has(ws.activityId)) {
      clients.get(ws.activityId).delete(ws);
    }
  });
});

function broadcast(message) {
  const { activity_id } = message;
  if (clients.has(activity_id)) {
    const data = JSON.stringify(message);
    clients.get(activity_id).forEach((client) => {
      if (client.readyState === 1) {
        client.send(data);
      }
    });
  }
}

// ============ 注册新路由 ============

// 设置 db 引用供其他模块使用
app.set('db', db);

// 导入并注册新路由
const authRouter = require('./api-auth');
const friendsRouter = require('./api-friends');
const discoverRouter = require('./api-discover');
const searchRouter = require('./api-search');
const recommendRouter = require('./api-recommend');
const chatRouter = require('./api-chat');
const contentRouter = require('./api-content');

app.use('/api/auth', authRouter);
app.use('/api/friends', friendsRouter);
app.use('/api/discover', discoverRouter);
app.use('/api/search', searchRouter);
app.use('/api/recommend', recommendRouter);
app.use('/api/chat', chatRouter);
app.use('/api/content', contentRouter);

// ============ 启动服务 ============

const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
  console.log(`🚀 三省六部 API 服务已启动：http://localhost:${PORT}`);
  console.log(`📡 WebSocket: ws://localhost:${PORT}/ws`);
  console.log(`🔐 认证 API: /api/auth (会员注册/登录)`);
  console.log(`👥 好友 API: /api/friends`);
  console.log(`🔍 发现 API: /api/discover`);
  console.log(`🔎 搜索 API: /api/search`);
  console.log(`⭐ 推荐 API: /api/recommend`);
  console.log(`💬 群聊 API: /api/chat (腾讯云 IM)`);
  console.log(`📋 内容沉淀 API: /api/content (活动回顾/精华消息/照片墙/统计)`);
});
