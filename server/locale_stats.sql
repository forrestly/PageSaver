-- ============================================================
-- 中英文统计：一条 SQL 解决「表里看不出语言」的问题
-- 在 Supabase SQL Editor 执行（可重复执行，不会重复加列）
--
-- 做了什么：
--   1. usage_log 增加 locale 列（zh-CN / en-US），客户端每次上报都带
--   2. 历史数据按 client_version 后缀（-en）回填一次
--   3. language_stats        按语言分组的总览（安装数/活跃/各功能次数）
--   4. install_stats         重建为「总数 + 中文 + 英文」并排，仍是一行
--   5. feature_usage_by_locale 按语言 + 功能分组的明细
-- ============================================================

-- 1) 加语言列
ALTER TABLE public.usage_log ADD COLUMN IF NOT EXISTS locale text;

-- 2) 回填历史数据（旧数据只有 client_version，用它推断；英文包是 2.0-vsto-en）
UPDATE public.usage_log
SET locale = CASE WHEN client_version LIKE '%-en' THEN 'en-US' ELSE 'zh-CN' END
WHERE locale IS NULL OR locale = '';

-- 3) 语言分组总览
DROP VIEW IF EXISTS public.language_stats;
CREATE VIEW public.language_stats AS
WITH t AS (
  SELECT *,
         COALESCE(NULLIF(locale, ''),
                  CASE WHEN client_version LIKE '%-en' THEN 'en-US' ELSE 'zh-CN' END) AS loc
  FROM public.usage_log
)
SELECT
  loc                                                              AS locale,
  count(DISTINCT client_id) FILTER (WHERE event = 'install')        AS installs,
  count(DISTINCT client_id) FILTER (WHERE event <> 'install')       AS active_users,
  count(*)                  FILTER (WHERE event = 'save_pptx')      AS save_pptx_calls,
  count(*)                  FILTER (WHERE event = 'save_pdf')       AS save_pdf_calls,
  count(*)                  FILTER (WHERE event = 'mail')           AS mail_calls,
  count(*)                  FILTER (WHERE event <> 'install')       AS total_feature_calls,
  max(created_at)                                                   AS last_seen_at
FROM t
GROUP BY loc
ORDER BY installs DESC;

-- 4) 总览：中文/英文并排（保持单行，Table Editor 里一眼能看到）
DROP VIEW IF EXISTS public.install_stats;
CREATE VIEW public.install_stats AS
WITH t AS (
  SELECT *,
         COALESCE(NULLIF(locale, ''),
                  CASE WHEN client_version LIKE '%-en' THEN 'en-US' ELSE 'zh-CN' END) AS loc
  FROM public.usage_log
)
SELECT
  count(DISTINCT client_id) FILTER (WHERE event = 'install')                     AS total_installs,
  count(DISTINCT client_id) FILTER (WHERE event = 'install' AND loc = 'zh-CN')   AS zh_installs,
  count(DISTINCT client_id) FILTER (WHERE event = 'install' AND loc = 'en-US')   AS en_installs,
  count(DISTINCT client_id) FILTER (WHERE event <> 'install')                    AS active_clients,
  count(DISTINCT client_id) FILTER (WHERE event <> 'install' AND loc = 'zh-CN')  AS zh_active_clients,
  count(DISTINCT client_id) FILTER (WHERE event <> 'install' AND loc = 'en-US')  AS en_active_clients,
  count(*)                  FILTER (WHERE event <> 'install')                    AS total_feature_calls,
  count(*)                  FILTER (WHERE event = 'save_pptx')                   AS save_pptx_count,
  count(*)                  FILTER (WHERE event = 'save_pdf')                    AS save_pdf_count,
  count(*)                  FILTER (WHERE event = 'mail')                        AS mail_count,
  max(created_at)           FILTER (WHERE event = 'install')                     AS last_install_at,
  max(created_at)           FILTER (WHERE event <> 'install')                    AS last_used_at
FROM t;

-- 5) 功能使用明细：按语言 + 功能分组
DROP VIEW IF EXISTS public.feature_usage_by_locale;
CREATE VIEW public.feature_usage_by_locale AS
WITH t AS (
  SELECT *,
         COALESCE(NULLIF(locale, ''),
                  CASE WHEN client_version LIKE '%-en' THEN 'en-US' ELSE 'zh-CN' END) AS loc
  FROM public.usage_log
)
SELECT
  loc                        AS locale,
  event,
  count(*)                   AS total_calls,
  count(DISTINCT client_id)  AS unique_users,
  sum(slide_count)           AS total_slides,
  max(created_at)            AS last_used_at
FROM t
WHERE event <> 'install'
GROUP BY loc, event
ORDER BY locale, total_calls DESC;

-- 6) 让客户端/浏览器也能读这些视图（匿名只读）
GRANT SELECT ON public.language_stats        TO anon;
GRANT SELECT ON public.install_stats         TO anon;
GRANT SELECT ON public.feature_usage_by_locale TO anon;

-- 验证
SELECT * FROM public.install_stats;
SELECT * FROM public.language_stats;
