-- 修复：跑完 install_stats.sql 后 anon 无法 INSERT 的问题
-- 在 Supabase SQL Editor 执行本文件。

-- 先删再建，避免同名策略已存在导致冲突
DROP POLICY IF EXISTS anon_can_insert ON public.usage_log;

-- 允许匿名客户端写入统计事件（只读仍被 RLS 拦截，安全边界不变）
CREATE POLICY anon_can_insert ON public.usage_log
  FOR INSERT TO anon
  WITH CHECK (true);

-- 验证：执行下面这句应返回策略列表
-- SELECT policyname, cmd, roles FROM pg_policies WHERE tablename = 'usage_log';
