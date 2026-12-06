-- 英文广告位：与中文广告完全独立的一套云端字段
-- 在 Supabase SQL Editor 执行（anon key 只有 SELECT 权限，改配置必须走 SQL Editor）
--
-- 客户端行为（1.0.0.8+）：
--   英文版读 ad_image_url_en / ad_link_en / ad_caption_en
--   中文版读 ad_image_url   / ad_link   / ad_caption
--   英文版未配置英文图时退回安装包自带横幅，不会显示中文广告图。
--
-- 换英文广告素材时：改 ad_image_url_en（建议同时把 ?v= 数字 +1 绕开 CDN 缓存），
-- 然后把 config_version +1，客户端下次启动 PowerPoint 就会拉到新图。

-- 1) 补齐英文列（可重复执行）
ALTER TABLE public.app_config
  ADD COLUMN IF NOT EXISTS ad_image_url_en text,
  ADD COLUMN IF NOT EXISTS ad_link_en      text,
  ADD COLUMN IF NOT EXISTS ad_caption_en   text;

-- 2) 投放英文广告（PageSaver 自家推广页）
UPDATE public.app_config
SET ad_image_url_en = 'https://forrestly.github.io/PageSaver/ad-banner-en.png?v=1',
    ad_link_en      = 'https://forrestly.github.io/PageSaver/?lang=en',
    ad_caption_en   = 'PPT Page Saver - click to learn more',
    config_version  = 3,
    updated_at      = now()
WHERE id = 1;

-- 3) 验证
SELECT config_version,
       ad_enabled,
       ad_image_url,    ad_link,    ad_caption,
       ad_image_url_en, ad_link_en, ad_caption_en
FROM public.app_config WHERE id = 1;

-- 以后只换英文图（记得 version 一起 +1）：
-- UPDATE public.app_config
-- SET ad_image_url_en = 'https://forrestly.github.io/PageSaver/ad-banner-en-v2.png?v=2',
--     config_version = 4, updated_at = now()
-- WHERE id = 1;

-- 临时撤下英文广告（保留中文）：
-- UPDATE public.app_config SET ad_image_url_en = NULL, config_version = 5, updated_at = now() WHERE id = 1;
