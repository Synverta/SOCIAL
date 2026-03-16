/**
 * 用户认证模块
 * 功能：用户注册、登录、JWT Token 验证
 */

const express = require('express');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const { v4: uuidv4 } = require('uuid');

const router = express.Router();
const JWT_SECRET = process.env.JWT_SECRET || 'sansheng-jwt-secret-key-2026';
const JWT_EXPIRES_IN = '7d';
const SALT_ROUNDS = 10;

/**
 * JWT 验证中间件
 * 验证请求头中的 Authorization: Bearer <token>
 */
function authMiddleware(req, res, next) {
  const authHeader = req.headers.authorization;
  
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Unauthorized: No token provided' });
  }
  
  const token = authHeader.substring(7); // 移除 'Bearer ' 前缀
  
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    req.user = decoded; // { id, username, iat, exp }
    next();
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({ error: 'Unauthorized: Token expired' });
    }
    return res.status(401).json({ error: 'Unauthorized: Invalid token' });
  }
}

/**
 * POST /api/auth/register
 * 用户注册：用户名 + 密码
 */
router.post('/register', async (req, res) => {
  const { username, password } = req.body;
  
  // 参数验证
  if (!username || !password) {
    return res.status(400).json({ error: 'Username and password are required' });
  }
  
  if (password.length < 6) {
    return res.status(400).json({ error: 'Password must be at least 6 characters' });
  }
  
  const db = req.app.get('db');
  const id = uuidv4();
  
  try {
    // 检查用户名是否已存在
    const existing = db.prepare('SELECT id FROM users WHERE username = ?').get(username);
    if (existing) {
      return res.status(400).json({ error: 'Username already exists' });
    }
    
    // 密码加密
    const passwordHash = await bcrypt.hash(password, SALT_ROUNDS);
    
    // 创建用户
    db.prepare(`
      INSERT INTO users (id, username, password_hash, created_at)
      VALUES (?, ?, ?, CURRENT_TIMESTAMP)
    `).run(id, username, passwordHash);
    
    // 生成 JWT token
    const token = jwt.sign({ id, username }, JWT_SECRET, { expiresIn: JWT_EXPIRES_IN });
    
    res.status(201).json({
      message: 'Registration successful',
      user: { id, username },
      token
    });
  } catch (err) {
    console.error('Registration error:', err);
    res.status(500).json({ error: 'Registration failed' });
  }
});

/**
 * POST /api/auth/login
 * 用户登录：验证用户名密码，返回 JWT token
 */
router.post('/login', async (req, res) => {
  const { username, password } = req.body;
  
  // 参数验证
  if (!username || !password) {
    return res.status(400).json({ error: 'Username and password are required' });
  }
  
  const db = req.app.get('db');
  
  try {
    // 查找用户
    const user = db.prepare('SELECT * FROM users WHERE username = ?').get(username);
    if (!user) {
      return res.status(401).json({ error: 'Invalid username or password' });
    }
    
    // 验证密码
    const validPassword = await bcrypt.compare(password, user.password_hash);
    if (!validPassword) {
      return res.status(401).json({ error: 'Invalid username or password' });
    }
    
    // 生成 JWT token
    const token = jwt.sign({ id: user.id, username: user.username }, JWT_SECRET, { expiresIn: JWT_EXPIRES_IN });
    
    // 可选：生成 refresh token 并存储
    const refreshToken = uuidv4();
    db.prepare(`
      INSERT INTO refresh_tokens (user_id, token, expires_at)
      VALUES (?, ?, datetime('now', '+30 days'))
    `).run(user.id, refreshToken);
    
    res.json({
      message: 'Login successful',
      user: { id: user.id, username: user.username },
      token,
      refreshToken
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ error: 'Login failed' });
  }
});

/**
 * GET /api/auth/me
 * 获取当前用户信息（需要 token）
 */
router.get('/me', authMiddleware, (req, res) => {
  const db = req.app.get('db');
  const userId = req.user.id;
  
  try {
    const user = db.prepare('SELECT id, username, avatar_url, created_at FROM users WHERE id = ?').get(userId);
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }
    
    res.json({ user });
  } catch (err) {
    console.error('Get user error:', err);
    res.status(500).json({ error: 'Failed to get user info' });
  }
});

/**
 * POST /api/auth/refresh
 * 刷新 token（使用 refresh token）
 */
router.post('/refresh', async (req, res) => {
  const { refreshToken } = req.body;
  
  if (!refreshToken) {
    return res.status(400).json({ error: 'Refresh token required' });
  }
  
  const db = req.app.get('db');
  
  try {
    // 验证 refresh token
    const tokenRecord = db.prepare('SELECT * FROM refresh_tokens WHERE token = ? AND expires_at > datetime()').get(refreshToken);
    if (!tokenRecord) {
      return res.status(401).json({ error: 'Invalid or expired refresh token' });
    }
    
    // 获取用户信息
    const user = db.prepare('SELECT id, username FROM users WHERE id = ?').get(tokenRecord.user_id);
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }
    
    // 生成新的 access token
    const newToken = jwt.sign({ id: user.id, username: user.username }, JWT_SECRET, { expiresIn: JWT_EXPIRES_IN });
    
    res.json({ token: newToken });
  } catch (err) {
    console.error('Refresh token error:', err);
    res.status(500).json({ error: 'Token refresh failed' });
  }
});

/**
 * POST /api/auth/logout
 * 用户登出（使 refresh token 失效）
 */
router.post('/logout', authMiddleware, (req, res) => {
  const { refreshToken } = req.body;
  const db = req.app.get('db');
  
  if (refreshToken) {
    db.prepare('DELETE FROM refresh_tokens WHERE token = ?').run(refreshToken);
  }
  
  res.json({ message: 'Logout successful' });
});

module.exports = router;
module.exports.authMiddleware = authMiddleware;
