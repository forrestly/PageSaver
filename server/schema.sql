-- PPT 页面另存助手 — Supabase 数据库结构
-- 在 Supabase 控制台 SQL Editor 里整体执行。可重复执行（IF NOT EXISTS）。

-- ========== 1. 用户资料表 ==========
-- 与 auth.users 一对一，VIP 状态由管理员在此标记。
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  is_vip boolean not null default false,
  vip_until timestamptz,
  created_at timestamptz not null default now()
);

-- 新用户注册时自动建资料行
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email)
  values (new.id, new.email)
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ========== 2. 配置表 ==========
-- 一行单例，存广告位、公告、功能开关、配置版本号。
-- 客户端每次启动 GET 一次，版本比对后才更新本地缓存。
create table if not exists public.app_config (
  id int primary key default 1 check (id = 1),
  config_version int not null default 1,
  -- 广告位
  ad_enabled boolean not null default false,
  ad_image_url text not null default '',
  ad_link text not null default '',
  ad_caption text not null default '广告位招商中',
  -- 公告（成功弹窗里可选展示）
  announcement text not null default '',
  -- 功能开关
  feature_mail boolean not null default true,
  feature_pdf boolean not null default true,
  updated_at timestamptz not null default now()
);

insert into public.app_config (id) values (1) on conflict (id) do nothing;

-- ========== 3. 使用统计表 ==========
create table if not exists public.usage_log (
  id bigint generated always as identity primary key,
  user_id uuid references auth.users(id) on delete set null,
  event text not null,          -- save_pptx / save_pdf / mail / login
  slide_count int,
  client_version text,
  created_at timestamptz not null default now()
);

create index if not exists usage_log_created_idx on public.usage_log (created_at desc);

-- ========== 4. RLS 策略 ==========
alter table public.profiles enable row level security;
alter table public.app_config enable row level security;
alter table public.usage_log enable row level security;

-- profiles：用户只能读自己的资料
drop policy if exists "own profile read" on public.profiles;
create policy "own profile read" on public.profiles
  for select to authenticated using (auth.uid() = id);

-- app_config：所有人可读（含未登录的匿名用户）——广告和公告本来就是给所有人看的
drop policy if exists "config public read" on public.app_config;
create policy "config public read" on public.app_config
  for select to anon, authenticated using (true);

-- usage_log：允许匿名与登录用户插入自己的记录；不允许任何人读取（统计只在后台看）
drop policy if exists "usage insert" on public.usage_log;
create policy "usage insert" on public.usage_log
  for insert to anon, authenticated with check (true);

-- ========== 5. 常用管理查询（注释保存，需要时复制执行） ==========
-- 查看某个用户 VIP 状态：
--   select email, is_vip, vip_until from public.profiles where email = 'someone@example.com';
-- 开通 VIP：
--   update public.profiles set is_vip = true, vip_until = now() + interval '1 year' where email = 'someone@example.com';
-- 改广告位：
--   update public.app_config set
--     config_version = config_version + 1,
--     ad_enabled = true,
--     ad_image_url = 'https://your.cdn/ad.png',
--     ad_link = 'https://your-product.com',
--     ad_caption = '赞助商文字',
--     updated_at = now()
--   where id = 1;
-- 看使用量：
--   select event, count(*) from public.usage_log where created_at > now() - interval '7 days' group by event;
