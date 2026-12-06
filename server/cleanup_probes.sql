-- 清理联调阶段写入的探针数据（probe_* 事件），在 Supabase SQL Editor 执行
-- 匿名 key 只有 INSERT 权限，RLS 会静默拦截 DELETE，所以必须在 SQL Editor 用 postgres 身份跑

DELETE FROM public.usage_log WHERE event LIKE 'probe%';

-- 确认清理结果：应该是空表
SELECT event, count(*) FROM public.usage_log GROUP BY event;
SELECT * FROM public.install_stats;
