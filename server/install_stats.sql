-- PPT 页面另存助手：安装统计
-- 在 Supabase 控制台左侧 SQL Editor 里执行本文件。
-- 客户端会用 anon key 写入 event='install' + client_id，
-- 本机 client_id 存在 %LOCALAPPDATA%\PptPageSaver\client_id.txt，
-- 后端按 client_id 去重即为安装数。

-- 1) usage_log 加 client_id 列（匿名安装标识）
ALTER TABLE public.usage_log
  ADD COLUMN IF NOT EXISTS client_id text;

-- 2) 建索引，方便按事件/客户端统计
CREATE INDEX IF NOT EXISTS usage_log_event_idx
  ON public.usage_log (event);
CREATE INDEX IF NOT EXISTS usage_log_client_id_idx
  ON public.usage_log (client_id);

-- 3) 统计视图：总安装数、各事件次数、使用过的客户端数
CREATE OR REPLACE VIEW public.install_stats AS
SELECT
  (SELECT count(DISTINCT client_id) FROM public.usage_log WHERE event = 'install')          AS total_installs,
  (SELECT count(DISTINCT client_id) FROM public.usage_log WHERE event <> 'install')         AS active_clients,
  (SELECT count(*) FROM public.usage_log WHERE event = 'save_pptx')                          AS save_pptx_count,
  (SELECT count(*) FROM public.usage_log WHERE event = 'save_pdf')                           AS save_pdf_count,
  (SELECT count(*) FROM public.usage_log WHERE event = 'mail')                               AS mail_count,
  (SELECT max(created_at) FROM public.usage_log WHERE event = 'install')                     AS last_install_at;

-- 4) RLS：anon 只能 INSERT，不能 SELECT/UPDATE/DELETE（保持现有策略，显式写清楚）
ALTER TABLE public.usage_log ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'usage_log' AND policyname = 'anon_can_insert'
  ) THEN
    CREATE POLICY anon_can_insert ON public.usage_log
      FOR INSERT TO anon WITH CHECK (true);
  END IF;
END $$;

-- 5) 验证：查看统计结果（在 SQL Editor 里跑，anon 在客户端读不到）
-- SELECT * FROM public.install_stats;
