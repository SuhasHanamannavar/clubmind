-- ============================================================
-- ClubHub – Supabase Database Schema
-- Run this in: Supabase Dashboard → SQL Editor → New Query
-- ============================================================


-- ── 1. CLUBS ────────────────────────────────────────────────
create table clubs (
  id             uuid primary key default gen_random_uuid(),
  name           text not null,
  code           char(6) not null unique,
  password_hash  text not null,
  lead_member_id uuid,
  created_at     timestamptz default now()
);

create index idx_clubs_code on clubs(code);


-- ── 2. MEMBERS ──────────────────────────────────────────────
create table members (
  id           uuid primary key default gen_random_uuid(),
  club_id      uuid not null references clubs(id) on delete cascade,
  display_name text not null,
  is_lead      boolean default false,
  joined_at    timestamptz default now()
);

alter table clubs
  add constraint fk_clubs_lead
  foreign key (lead_member_id) references members(id)
  on delete set null;

create index idx_members_club_id on members(club_id);


-- ── 3. ENTRIES (shared feed) ─────────────────────────────────
create table entries (
  id         uuid primary key default gen_random_uuid(),
  club_id    uuid not null references clubs(id) on delete cascade,
  member_id  uuid not null references members(id) on delete cascade,
  body       text not null,
  created_at timestamptz default now()
);

create index idx_entries_club_created on entries(club_id, created_at desc);


-- ── ROW LEVEL SECURITY ───────────────────────────────────────
alter table clubs   enable row level security;
alter table members enable row level security;
alter table entries enable row level security;

create policy "Public club lookup" on clubs for select using (true);
create policy "Members can view members" on members for select using (true);
create policy "Members can read entries" on entries for select using (true);


-- ── REALTIME ─────────────────────────────────────────────────
alter publication supabase_realtime add table entries;


-- ── CODE GENERATOR FUNCTION ──────────────────────────────────
create or replace function generate_club_code()
returns char(6) language plpgsql as $$
declare
  chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  code  char(6);
  taken boolean;
begin
  loop
    code := '';
    for i in 1..6 loop
      code := code || substr(chars, floor(random() * length(chars) + 1)::int, 1);
    end loop;
    select exists(select 1 from clubs where clubs.code = code) into taken;
    exit when not taken;
  end loop;
  return code;
end;
$$;


-- ── SAMPLE DATA (delete before production) ───────────────────
insert into clubs (name, code, password_hash)
values ('Photography Society', 'PHX4A2', '$2b$10$placeholder');

insert into members (club_id, display_name, is_lead)
values ((select id from clubs where code = 'PHX4A2'), 'Arjun R.', true);

update clubs set lead_member_id = (
  select id from members where club_id = (select id from clubs where code = 'PHX4A2') limit 1
) where code = 'PHX4A2';

insert into members (club_id, display_name, is_lead)
values ((select id from clubs where code = 'PHX4A2'), 'Divya S.', false);

insert into entries (club_id, member_id, body)
values (
  (select id from clubs where code = 'PHX4A2'),
  (select id from members where display_name = 'Arjun R.' limit 1),
  'Next photowalk is Saturday 6am — Cubbon Park. Bring ND filters!'
);
