#!/usr/bin/env node
/**
 * 三省六部 App - 测试数据生成脚本
 * 功能：创建测试用户、活动、消息、好友关系等
 */

const Database = require('better-sqlite3');
const path = require('path');
const { v4: uuidv4 } = require('uuid');
const bcrypt = require('bcrypt');

const dbPath = path.join(__dirname, '../data/app.db');
const db = new Database(dbPath);

console.log('📦 开始创建测试数据...\n');

// 1. 创建测试用户
console.log('1️⃣ 创建测试用户...');
const users = [
  { id: uuidv4(), username: 'user1', password: '123456' },
  { id: uuidv4(), username: 'user2', password: '123456' },
  { id: uuidv4(), username: 'user3', password: '123456' },
  { id: uuidv4(), username: 'admin', password: 'admin888' },
];

for (const user of users) {
  const passwordHash = bcrypt.hashSync(user.password, 10);
  try {
    db.prepare(`
      INSERT INTO users (id, username, password_hash, avatar_url, created_at)
      VALUES (?, ?, ?, ?, datetime('now'))
    `).run(user.id, user.username, passwordHash, `https://api.dicebear.com/7.x/avataaars/svg?seed=${user.username}`);
    console.log(`   ✅ 用户：${user.username} (ID: ${user.id.substring(0, 8)}...)`);
  } catch (err) {
    if (err.message.includes('UNIQUE')) {
      console.log(`   ⏭️  用户已存在：${user.username}`);
    } else {
      throw err;
    }
  }
}

// 2. 创建测试活动
console.log('\n2️⃣ 创建测试活动...');
const activities = [
  { title: '周末爬山活动', description: '一起去爬香山，欣赏秋天的红叶', location: '北京香山公园' },
  { title: '技术分享会', description: 'React 19 新特性分享', location: '中关村咖啡馆' },
  { title: '美食探店', description: '探索北京胡同里的老字号', location: '南锣鼓巷' },
  { title: '读书交流会', description: '每月一次的读书分享活动', location: '朝阳区图书馆' },
];

const activityIds = [];
for (const activity of activities) {
  const id = uuidv4();
  activityIds.push(id);
  try {
    db.prepare(`
      INSERT INTO activities (id, title, description, creator_id, location, start_time, status, created_at)
      VALUES (?, ?, ?, ?, ?, datetime('now', '+7 days'), 'active', datetime('now'))
    `).run(id, activity.title, activity.description, users[0].id, activity.location);
    console.log(`   ✅ 活动：${activity.title}`);
  } catch (err) {
    console.log(`   ⚠️  活动创建失败：${activity.title}`);
  }
}

// 3. 添加活动成员
console.log('\n3️⃣ 添加活动成员...');
for (let i = 0; i < activityIds.length; i++) {
  const activityId = activityIds[i];
  const memberCount = Math.min(i + 2, users.length);
  for (let j = 0; j < memberCount; j++) {
    try {
      db.prepare(`
        INSERT OR IGNORE INTO activity_members (activity_id, user_id, role)
        VALUES (?, ?, ?)
      `).run(activityId, users[j].id, j === 0 ? 'creator' : 'member');
    } catch (err) {
      // 忽略重复
    }
  }
  console.log(`   ✅ 活动 ${i + 1} 添加了 ${memberCount} 名成员`);
}

// 4. 创建测试消息
console.log('\n4️⃣ 创建测试消息...');
const messages = [
  { content: '大家好！周末有空一起去爬山吗？', type: 'text' },
  { content: '我来报名！', type: 'text' },
  { content: '算我一个！', type: 'text' },
  { content: '活动几点开始？', type: 'text' },
  { content: '早上 8 点集合', type: 'text' },
];

for (let i = 0; i < messages.length && i < activityIds.length; i++) {
  const msg = messages[i];
  const msgId = uuidv4();
  try {
    db.prepare(`
      INSERT INTO messages (id, activity_id, user_id, content, message_type, created_at)
      VALUES (?, ?, ?, ?, ?, datetime('now', '-${i} hours'))
    `).run(msgId, activityIds[i % activityIds.length], users[i % users.length].id, msg.content, msg.type);
    console.log(`   ✅ 消息：${msg.content.substring(0, 20)}...`);
  } catch (err) {
    console.log(`   ⚠️  消息创建失败`);
  }
}

// 5. 创建好友关系
console.log('\n5️⃣ 创建好友关系...');
const friendships = [
  { user: users[0], friend: users[1] },
  { user: users[0], friend: users[2] },
  { user: users[1], friend: users[2] },
];

for (const friendship of friendships) {
  const id = uuidv4();
  try {
    db.prepare(`
      INSERT INTO friends (id, user_id, friend_id, from_id, status, friend_since, created_at)
      VALUES (?, ?, ?, ?, 'accepted', datetime('now'), datetime('now'))
    `).run(id, friendship.user.id, friendship.friend.id, friendship.user.id);
    console.log(`   ✅ 好友：${friendship.user.username} ↔ ${friendship.friend.username}`);
  } catch (err) {
    if (err.message.includes('UNIQUE')) {
      console.log(`   ⏭️  好友关系已存在`);
    } else {
      console.log(`   ⚠️  好友创建失败`);
    }
  }
}

// 6. 创建精华消息
console.log('\n6️⃣ 创建精华消息...');
try {
  const highlightId = uuidv4();
  const firstMsg = db.prepare('SELECT id, activity_id, user_id FROM messages LIMIT 1').get();
  if (firstMsg) {
    db.prepare(`
      INSERT INTO highlights (id, message_id, activity_id, user_id, reason, created_at)
      VALUES (?, ?, ?, ?, ?, datetime('now'))
    `).run(highlightId, firstMsg.id, firstMsg.activity_id, firstMsg.user_id, '优质内容推荐');
    console.log(`   ✅ 精华消息已创建`);
  }
} catch (err) {
  console.log(`   ⚠️  精华消息创建失败`);
}

// 7. 创建活动回顾
console.log('\n7️⃣ 创建活动回顾...');
for (const activityId of activityIds) {
  try {
    const participantCount = db.prepare('SELECT COUNT(*) as count FROM activity_members WHERE activity_id = ?').get(activityId).count;
    const messageCount = db.prepare('SELECT COUNT(*) as count FROM messages WHERE activity_id = ?').get(activityId).count;
    
    db.prepare(`
      INSERT OR REPLACE INTO activity_summaries (activity_id, summary, participant_count, message_count, generated_at)
      VALUES (?, ?, ?, ?, datetime('now'))
    `).run(activityId, '精彩活动回顾', participantCount, messageCount);
    console.log(`   ✅ 活动回顾：${activityId.substring(0, 8)}...`);
  } catch (err) {
    console.log(`   ⚠️  活动回顾创建失败`);
  }
}

console.log('\n✅ 测试数据创建完成！\n');
console.log('📊 数据统计:');
console.log(`   - 用户：${users.length} 个`);
console.log(`   - 活动：${activities.length} 个`);
console.log(`   - 消息：${messages.length} 条`);
console.log(`   - 好友关系：${friendships.length} 对`);
console.log(`   - 精华消息：1 条`);
console.log(`   - 活动回顾：${activities.length} 个\n`);

db.close();
