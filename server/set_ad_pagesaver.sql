-- 投放第一个广告：PageSaver 自家推广
-- 在 Supabase SQL Editor 执行（anon key 没有 UPDATE 权限，必须走 SQL Editor）
-- config_version 从 1 提到 2，客户端下次开 PowerPoint 才会重新拉取配置

UPDATE public.app_config
SET ad_enabled = true,
    ad_image_url = 'https://forrestly.github.io/PageSaver/ad-banner.png',
    ad_link = 'https://forrestly.github.io/PageSaver/',
    ad_caption = 'PPT 页面另存助手 · 点击了解',
    config_version = 2,
    updated_at = now()
WHERE id = 1;

-- 验证
SELECT config_version, ad_enabled, ad_image_url, ad_link, ad_caption
FROM public.app_config WHERE id = 1;

-- 撤下广告时执行这段（把 config_version 再 +1 才会推到客户端）：
-- UPDATE public.app_config SET ad_enabled = false, config_version = 3 WHERE id = 1;
