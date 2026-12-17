-- Escargo: Supabase schema for the garage website and staff dashboard
-- Escargo garage schema (applied to Supabase project "Escargo")

create table public.garage_staff (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'staff' check (role in ('owner','staff')),
  email text not null default '',
  created_at timestamptz not null default now()
);
create or replace function public.is_garage_staff() returns boolean
language sql stable security definer set search_path = public as
$$ select exists(select 1 from public.garage_staff where user_id = auth.uid()) $$;
create or replace function public.is_garage_owner() returns boolean
language sql stable security definer set search_path = public as
$$ select exists(select 1 from public.garage_staff where user_id = auth.uid() and role = 'owner') $$;
revoke all on function public.is_garage_staff() from public, anon;
revoke all on function public.is_garage_owner() from public, anon;
grant execute on function public.is_garage_staff() to authenticated;
grant execute on function public.is_garage_owner() to authenticated;

create table public.garage_services (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default 'Workshop' check (category in ('Workshop','Tyres','Diagnostics','NCT')),
  price numeric not null default 0,
  active boolean not null default true,
  sample boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.garage_customers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  phone text not null default '',
  email text not null default '',
  county text not null default 'Dublin',
  sample boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.garage_bookings (
  id uuid primary key default gen_random_uuid(),
  ref bigint generated always as identity (start with 1001),
  customer_id uuid references public.garage_customers(id) on delete set null,
  reg text not null default '',
  service text not null,
  category text not null default 'Workshop',
  booking_date date not null default current_date,
  price numeric not null default 0,
  status text not null default 'Booked' check (status in ('Booked','In workshop','Completed','Cancelled')),
  sample boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.garage_enquiries (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 200),
  phone text not null default '' check (char_length(phone) <= 50),
  email text not null default '' check (char_length(email) <= 200),
  reg text not null default '' check (char_length(reg) <= 20),
  message text not null default '' check (char_length(message) <= 4000),
  handled boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.garage_staff enable row level security;
alter table public.garage_services enable row level security;
alter table public.garage_customers enable row level security;
alter table public.garage_bookings enable row level security;
alter table public.garage_enquiries enable row level security;

create policy "staff read own row" on public.garage_staff for select to authenticated using (user_id = auth.uid());
create policy "owner reads staff" on public.garage_staff for select to authenticated using (public.is_garage_owner());
create policy "owner updates staff" on public.garage_staff for update to authenticated using (public.is_garage_owner()) with check (public.is_garage_owner());
create policy "owner removes staff" on public.garage_staff for delete to authenticated using (public.is_garage_owner() and user_id <> auth.uid());
create policy "staff all services" on public.garage_services for all to authenticated using (public.is_garage_staff()) with check (public.is_garage_staff());
create policy "staff all customers" on public.garage_customers for all to authenticated using (public.is_garage_staff()) with check (public.is_garage_staff());
create policy "staff all bookings" on public.garage_bookings for all to authenticated using (public.is_garage_staff()) with check (public.is_garage_staff());
create policy "staff read enquiries" on public.garage_enquiries for select to authenticated using (public.is_garage_staff());
create policy "staff update enquiries" on public.garage_enquiries for update to authenticated using (public.is_garage_staff()) with check (public.is_garage_staff());
create policy "public can send enquiry" on public.garage_enquiries for insert to anon, authenticated with check (handled = false);

grant select, insert, update, delete on public.garage_services, public.garage_customers, public.garage_bookings to authenticated;
grant select, update, delete on public.garage_staff to authenticated;
grant select, update on public.garage_enquiries to authenticated;
grant insert on public.garage_enquiries to anon, authenticated;

-- Open sign-up: every signed-in account gets access; the very first account becomes owner.
create or replace function public.claim_garage_access() returns text
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); em text;
begin
  if uid is null then return 'none'; end if;
  if exists(select 1 from garage_staff where user_id = uid) then return 'staff'; end if;
  select lower(email) into em from auth.users where id = uid;
  perform pg_advisory_xact_lock(4242);
  insert into garage_staff(user_id, role, email)
  values (uid, case when exists(select 1 from garage_staff where role='owner') then 'staff' else 'owner' end, coalesce(em,''));
  return 'staff';
end $$;
revoke all on function public.claim_garage_access() from public, anon;
grant execute on function public.claim_garage_access() to authenticated;
