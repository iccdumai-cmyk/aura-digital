-- AURA DIGITAL — Supabase schema awal
-- Jalankan di Supabase Dashboard > SQL Editor sebagai pemilik project.
-- Seluruh tabel mengaktifkan RLS. Jangan pernah menaruh service_role key di browser.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.organizations (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 2 and 160),
  description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.organization_members (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','admin','editor','viewer','member')),
  created_at timestamptz not null default now(),
  unique (organization_id, user_id)
);

create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  organization_id uuid references public.organizations(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 240),
  document_type text not null default 'Dokumen',
  doc_number text,
  content text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.members (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  organization_id uuid references public.organizations(id) on delete cascade,
  full_name text not null check (char_length(full_name) between 1 and 180),
  role text not null default 'Anggota',
  email text,
  phone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.family_members (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  full_name text not null check (char_length(full_name) between 1 and 180),
  relationship text not null default 'Keluarga',
  generation integer not null default 1 check (generation between 1 and 20),
  father_name text,
  mother_name text,
  spouse_name text,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.wedding_invites (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  slug text not null unique,
  partner_one text not null,
  partner_two text not null,
  event_date text not null,
  event_time text,
  venue text,
  map_url text,
  invite_message text,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.wedding_rsvps (
  id uuid primary key default gen_random_uuid(),
  invite_id uuid not null references public.wedding_invites(id) on delete cascade,
  guest_name text not null check (char_length(guest_name) between 1 and 180),
  attending boolean not null default true,
  message text,
  created_at timestamptz not null default now()
);

create index if not exists documents_user_created_idx on public.documents(user_id, created_at desc);
create index if not exists documents_org_created_idx on public.documents(organization_id, created_at desc);
create index if not exists members_user_created_idx on public.members(user_id, created_at desc);
create index if not exists members_org_created_idx on public.members(organization_id, created_at desc);
create index if not exists organization_members_user_idx on public.organization_members(user_id, organization_id);
create index if not exists family_members_user_generation_idx on public.family_members(user_id, generation, full_name);
create index if not exists wedding_invites_owner_idx on public.wedding_invites(owner_id, created_at desc);
create index if not exists wedding_rsvps_invite_idx on public.wedding_rsvps(invite_id, created_at desc);

create or replace function public.is_org_member(org_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.organizations o
    where o.id = org_id and o.owner_id = (select auth.uid())
  ) or exists (
    select 1 from public.organization_members om
    where om.organization_id = org_id and om.user_id = (select auth.uid())
  );
$$;

create or replace function public.is_org_owner(org_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.organizations o
    where o.id = org_id and o.owner_id = (select auth.uid())
  );
$$;

revoke all on function public.is_org_member(uuid) from public, anon;
revoke all on function public.is_org_owner(uuid) from public, anon;
grant execute on function public.is_org_member(uuid) to authenticated;
grant execute on function public.is_org_owner(uuid) to authenticated;

alter table public.profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
alter table public.documents enable row level security;
alter table public.members enable row level security;
alter table public.family_members enable row level security;
alter table public.wedding_invites enable row level security;
alter table public.wedding_rsvps enable row level security;

drop policy if exists "profile: read own" on public.profiles;
create policy "profile: read own" on public.profiles for select to authenticated using (id = (select auth.uid()));
drop policy if exists "profile: insert own" on public.profiles;
create policy "profile: insert own" on public.profiles for insert to authenticated with check (id = (select auth.uid()));
drop policy if exists "profile: update own" on public.profiles;
create policy "profile: update own" on public.profiles for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

drop policy if exists "organization: read member" on public.organizations;
create policy "organization: read member" on public.organizations for select to authenticated using (public.is_org_member(id));
drop policy if exists "organization: create as owner" on public.organizations;
create policy "organization: create as owner" on public.organizations for insert to authenticated with check (owner_id = (select auth.uid()));
drop policy if exists "organization: update owner" on public.organizations;
create policy "organization: update owner" on public.organizations for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
drop policy if exists "organization: delete owner" on public.organizations;
create policy "organization: delete owner" on public.organizations for delete to authenticated using (owner_id = (select auth.uid()));

drop policy if exists "organization member: read self or owner" on public.organization_members;
create policy "organization member: read self or owner" on public.organization_members for select to authenticated using (user_id = (select auth.uid()) or public.is_org_owner(organization_id));
drop policy if exists "organization member: add by owner" on public.organization_members;
create policy "organization member: add by owner" on public.organization_members for insert to authenticated with check (public.is_org_owner(organization_id));
drop policy if exists "organization member: update by owner" on public.organization_members;
create policy "organization member: update by owner" on public.organization_members for update to authenticated using (public.is_org_owner(organization_id)) with check (public.is_org_owner(organization_id));
drop policy if exists "organization member: remove by owner" on public.organization_members;
create policy "organization member: remove by owner" on public.organization_members for delete to authenticated using (public.is_org_owner(organization_id));

drop policy if exists "documents: read own or organization" on public.documents;
create policy "documents: read own or organization" on public.documents for select to authenticated using (user_id = (select auth.uid()) or (organization_id is not null and public.is_org_member(organization_id)));
drop policy if exists "documents: create as self" on public.documents;
create policy "documents: create as self" on public.documents for insert to authenticated with check (user_id = (select auth.uid()) and (organization_id is null or public.is_org_member(organization_id)));
drop policy if exists "documents: update own" on public.documents;
create policy "documents: update own" on public.documents for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()) and (organization_id is null or public.is_org_member(organization_id)));
drop policy if exists "documents: delete own" on public.documents;
create policy "documents: delete own" on public.documents for delete to authenticated using (user_id = (select auth.uid()));

drop policy if exists "members: read own or organization" on public.members;
create policy "members: read own or organization" on public.members for select to authenticated using (user_id = (select auth.uid()) or (organization_id is not null and public.is_org_member(organization_id)));
drop policy if exists "members: create as self" on public.members;
create policy "members: create as self" on public.members for insert to authenticated with check (user_id = (select auth.uid()) and (organization_id is null or public.is_org_member(organization_id)));
drop policy if exists "members: update own" on public.members;
create policy "members: update own" on public.members for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()) and (organization_id is null or public.is_org_member(organization_id)));
drop policy if exists "members: delete own" on public.members;
create policy "members: delete own" on public.members for delete to authenticated using (user_id = (select auth.uid()));

drop policy if exists "family: read own" on public.family_members;
create policy "family: read own" on public.family_members for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "family: insert own" on public.family_members;
create policy "family: insert own" on public.family_members for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists "family: update own" on public.family_members;
create policy "family: update own" on public.family_members for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists "family: delete own" on public.family_members;
create policy "family: delete own" on public.family_members for delete to authenticated using (user_id = (select auth.uid()));

drop policy if exists "wedding: owner and published read" on public.wedding_invites;
create policy "wedding: owner and published read" on public.wedding_invites for select to anon, authenticated using (is_published = true or owner_id = (select auth.uid()));
drop policy if exists "wedding: owner insert" on public.wedding_invites;
create policy "wedding: owner insert" on public.wedding_invites for insert to authenticated with check (owner_id = (select auth.uid()));
drop policy if exists "wedding: owner update" on public.wedding_invites;
create policy "wedding: owner update" on public.wedding_invites for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
drop policy if exists "wedding: owner delete" on public.wedding_invites;
create policy "wedding: owner delete" on public.wedding_invites for delete to authenticated using (owner_id = (select auth.uid()));

drop policy if exists "wedding RSVP: public submission" on public.wedding_rsvps;
create policy "wedding RSVP: public submission" on public.wedding_rsvps for insert to anon, authenticated with check (exists (select 1 from public.wedding_invites wi where wi.id = invite_id and wi.is_published = true));
drop policy if exists "wedding RSVP: owner read" on public.wedding_rsvps;
create policy "wedding RSVP: owner read" on public.wedding_rsvps for select to authenticated using (exists (select 1 from public.wedding_invites wi where wi.id = invite_id and wi.owner_id = (select auth.uid())));
drop policy if exists "wedding RSVP: owner delete" on public.wedding_rsvps;
create policy "wedding RSVP: owner delete" on public.wedding_rsvps for delete to authenticated using (exists (select 1 from public.wedding_invites wi where wi.id = invite_id and wi.owner_id = (select auth.uid())));

grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.organizations to authenticated;
grant select, insert, update, delete on public.organization_members to authenticated;
grant select, insert, update, delete on public.documents to authenticated;
grant select, insert, update, delete on public.members to authenticated;
grant select, insert, update, delete on public.family_members to authenticated;
grant select, insert, update, delete on public.wedding_invites to authenticated;
grant select on public.wedding_invites to anon;
grant select, delete on public.wedding_rsvps to authenticated;
grant insert on public.wedding_rsvps to anon, authenticated;

create table if not exists public.certificate_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  organization_id uuid references public.organizations(id) on delete set null,
  verification_code uuid not null unique default gen_random_uuid(),
  recipient_name text not null check (char_length(recipient_name) between 1 and 180),
  certificate_title text not null,
  issued_on text not null,
  status text not null default 'active' check (status in ('active','revoked')),
  created_at timestamptz not null default now()
);
create index if not exists certificate_records_user_idx on public.certificate_records(user_id, created_at desc);
alter table public.certificate_records enable row level security;

drop policy if exists "certificate record: read own or organization" on public.certificate_records;
create policy "certificate record: read own or organization" on public.certificate_records for select to authenticated using (user_id = (select auth.uid()) or (organization_id is not null and public.is_org_member(organization_id)));
drop policy if exists "certificate record: create as self" on public.certificate_records;
create policy "certificate record: create as self" on public.certificate_records for insert to authenticated with check (user_id = (select auth.uid()) and (organization_id is null or public.is_org_member(organization_id)));
drop policy if exists "certificate record: update own" on public.certificate_records;
create policy "certificate record: update own" on public.certificate_records for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()) and (organization_id is null or public.is_org_member(organization_id)));
drop policy if exists "certificate record: delete own" on public.certificate_records;
create policy "certificate record: delete own" on public.certificate_records for delete to authenticated using (user_id = (select auth.uid()));
grant select, insert, update, delete on public.certificate_records to authenticated;

create or replace function public.verify_certificate(p_code uuid)
returns table (recipient_name text, certificate_title text, organization_name text, issued_on text, status text)
language sql stable security definer
set search_path = ''
as $$
  select c.recipient_name, c.certificate_title, coalesce(o.name, ''), c.issued_on, c.status
  from public.certificate_records c
  left join public.organizations o on o.id = c.organization_id
  where c.verification_code = p_code;
$$;
revoke all on function public.verify_certificate(uuid) from public;
grant execute on function public.verify_certificate(uuid) to anon, authenticated;

create table if not exists public.platform_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.platform_admins enable row level security;
drop policy if exists "platform admin: read own" on public.platform_admins;
create policy "platform admin: read own" on public.platform_admins for select to authenticated using (user_id = (select auth.uid()));
grant select on public.platform_admins to authenticated;

create or replace function public.is_platform_admin()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (select 1 from public.platform_admins a where a.user_id = (select auth.uid()));
$$;
revoke all on function public.is_platform_admin() from public, anon;
grant execute on function public.is_platform_admin() to authenticated;

create or replace function public.admin_summary()
returns table (users_count bigint, organizations_count bigint, documents_count bigint, members_count bigint)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if not public.is_platform_admin() then
    raise exception 'Not authorized';
  end if;
  return query select
    (select count(*) from auth.users),
    (select count(*) from public.organizations),
    (select count(*) from public.documents),
    (select count(*) from public.members);
end;
$$;
revoke all on function public.admin_summary() from public, anon;
grant execute on function public.admin_summary() to authenticated;

create or replace function public.admin_user_list()
returns table (id uuid, email text, created_at timestamptz)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if not public.is_platform_admin() then
    raise exception 'Not authorized';
  end if;
  return query select u.id, u.email::text, u.created_at from auth.users u order by u.created_at desc limit 500;
end;
$$;
revoke all on function public.admin_user_list() from public, anon;
grant execute on function public.admin_user_list() to authenticated;

-- Data privat tidak memiliki policy anon. Pengunjung publik hanya dapat membaca
-- undangan terbit, mengirim RSVP, dan memeriksa kode melalui fungsi verifikasi.
-- Pemberian akses Super Admin dilakukan pemilik project lewat SQL Editor, bukan dari browser:
-- insert into public.platform_admins(user_id)
-- select id from auth.users where email = 'EMAIL_ADMIN_ANDA'
-- on conflict (user_id) do nothing;
