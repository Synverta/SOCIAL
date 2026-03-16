/**
 * 腾讯云 IM 配置文件
 * 
 * 注意：以下配置项需要皇上在腾讯云控制台申请后填写
 * - SDKAppID: 在腾讯云 IM 控制台创建应用后获得
 * - SecretKey: 在腾讯云 IM 控制台 -> 应用详情 -> 密钥信息中获取
 */

module.exports = {
  // 腾讯云 IM SDKAppID（必填）
  SDKAppID: process.env.TENCENT_IM_SDKAPPID || '1600131633',
  
  // 腾讯云 IM SecretKey（必填）
  SecretKey: process.env.TENCENT_IM_SECRETKEY || '34fd9d9dd0eb9637923065bcb5c0152eb46700c9017a0e2d5d5d867f5cf1dce3',
  
  // UserSig 过期时间（秒），默认 7 天
  ExpireTime: parseInt(process.env.TENCENT_IM_EXPIRE_TIME) || 604800,
  
  // API 域名（固定）
  RestAPIDomain: 'console.tim.qq.com',
  
  // API 版本（固定）
  APIVersion: 'v4'
};
