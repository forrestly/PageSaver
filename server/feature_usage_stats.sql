-- 功能使用次数统计（在 Supabase SQL Editor 执行）
-- 依赖：先执行 install_stats.sql（加 client_id 列）+ fix_insert_policy.sql（恢复写入）

-- 1) 按功能分组的累计使用次数 + 使用人数
DROP VIEW IF EXISTS public.feature_usage;
CREATE VIEW public.feature_usage AS
SELECT
  event,
  count(*)                       AS total_calls,
  count(DISTINCT client_id)      AS unique_users,
  sum(slide_count)               AS total_slides,
  min(created_at)                AS first_used_at,
  max(created_at)                AS last_used_at
FROM public.usage_log
WHERE event <> 'install'
GROUP BY event
ORDER BY total_calls DESC;

-- 2) 按天统计的趋势（最近 30 天）
DROP VIEW IF EXISTS public.daily_usage;
CREATE VIEW public.daily_usage AS
SELECT
  created_at::date               AS usage_date,
  event,
  count(*)                       AS calls,
  count(DISTINCT client_id)      AS users
FROM public.usage_log
WHERE event <> 'install'
  AND created_at >= now() - interval '30 days'
GROUP BY created_at::date, event
ORDER BY usage_date DESC, calls DESC;

-- 3) 总览（先删再建：PostgreSQL 不允许 CREATE OR REPLACE VIEW 改列顺序/名字，
--    否则报 42P16 cannot change name of view column）
DROP VIEW IF EXISTS public.install_stats;
CREATE VIEW public.install_stats AS
SELECT
  (SELECT count(DISTINCT client_id) FROM public.usage_log WHERE event = 'install')  AS total_installs,
  (SELECT count(DISTINCT client_id) FROM public.usage_log WHERE event <> 'install') AS active_clients,
  (SELECT count(*) FROM public.usage_log WHERE event <> 'install')                  AS total_feature_calls,
  (SELECT count(*) FROM public.usage_log WHERE event = 'save_pptx')                 AS save_pptx_count,
  (SELECT count(*) FROM public.usage_log WHERE event = 'save_pdf')                  AS save_pdf_count,
  (SELECT count(*) FROM public.usage_log WHERE event = 'mail')                      AS mail_count,
  (SELECT max(created_at) FROM public.usage_log WHERE event = 'install')            AS last_install_at,
  (SELECT max(created_at) FROM public.usage_log WHERE event <> 'install')           AS last_used_at;

-- 验证：
-- SELECT * FROM install_stats;
-- SELECT * FROM feature_usage;
-- SELECT * FROM daily_usage LIMIT 30;
