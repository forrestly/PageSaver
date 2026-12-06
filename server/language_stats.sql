-- 中英文版本统计（在 Supabase SQL Editor 执行）
-- 不新增表字段：英文安装包的 client_version = 2.0-vsto-en，中文 = 2.0-vsto。
-- 旧数据 client_version = 2.0-vsto 统一算中文。

DROP VIEW IF EXISTS public.language_usage;
CREATE VIEW public.language_usage AS
SELECT
  CASE WHEN client_version LIKE '%-en' THEN 'en-US' ELSE 'zh-CN' END AS locale,
  count(DISTINCT client_id) FILTER (WHERE event = 'install')     AS installs,
  count(DISTINCT client_id) FILTER (WHERE event <> 'install')    AS active_users,
  count(*) FILTER (WHERE event = 'save_pptx')                    AS save_pptx_calls,
  count(*) FILTER (WHERE event = 'save_pdf')                     AS save_pdf_calls,
  count(*) FILTER (WHERE event = 'mail')                         AS mail_calls,
  max(created_at)                                                AS last_seen_at
FROM public.usage_log
GROUP BY 1
ORDER BY installs DESC;

-- 验证：
-- SELECT * FROM language_usage;
