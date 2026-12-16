-- Schema iniziale per OutOfTheLoop (Museo Civico)
-- Tabelle: curators, artworks, cards, questions + Storage bucket artwork-images + RLS

create extension if not exists pgcrypto;

-- 1. Tabella curatori autorizzati (collegata a auth.users)
create table if not exists public.curators (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  display_name text,
  created_at timestamptz not null default now()
);

alter table public.curators enable row level security;

create or replace function public.is_curator()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.curators
    where user_id = auth.uid()
  );
$$;

create policy "curators_self_select"
  on public.curators
  for select
  to authenticated
  using (auth.uid() = user_id);

-- 2. Tabella opere (fonte unica di verita del catalogo)
create table if not exists public.artworks (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  artist text not null,
  year text not null,
  room text not null,
  catalog text not null,
  image_url text,
  approved boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.artworks enable row level security;

create policy "artworks_public_or_curator_select"
  on public.artworks
  for select
  to anon, authenticated
  using (approved = true or public.is_curator());

create policy "artworks_curator_insert"
  on public.artworks
  for insert
  to authenticated
  with check (public.is_curator());

create policy "artworks_curator_update"
  on public.artworks
  for update
  to authenticated
  using (public.is_curator())
  with check (public.is_curator());

create policy "artworks_curator_delete"
  on public.artworks
  for delete
  to authenticated
  using (public.is_curator());

-- 3. Tabella schede multilingue (una riga per opera/lingua)
create table if not exists public.cards (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null references public.artworks(id) on delete cascade,
  lang text not null check (lang in ('it', 'en', 'fr')),
  content text not null,
  updated_at timestamptz not null default now(),
  unique (artwork_id, lang)
);

create index if not exists idx_cards_artwork_id on public.cards(artwork_id);

alter table public.cards enable row level security;

create policy "cards_public_or_curator_select"
  on public.cards
  for select
  to anon, authenticated
  using (
    public.is_curator()
    or exists (
      select 1 from public.artworks a
      where a.id = artwork_id and a.approved = true
    )
  );

create policy "cards_curator_insert"
  on public.cards
  for insert
  to authenticated
  with check (public.is_curator());

create policy "cards_curator_update"
  on public.cards
  for update
  to authenticated
  using (public.is_curator())
  with check (public.is_curator());

create policy "cards_curator_delete"
  on public.cards
  for delete
  to authenticated
  using (public.is_curator());

-- 4. Tabella domande dei visitatori
create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null references public.artworks(id) on delete cascade,
  artwork_title text not null,
  question_text text not null,
  answer_text text,
  lang text not null check (lang in ('it', 'en', 'fr')),
  created_at timestamptz not null default now()
);

create index if not exists idx_questions_created_at on public.questions(created_at desc);

alter table public.questions enable row level security;

create policy "questions_curator_select"
  on public.questions
  for select
  to authenticated
  using (public.is_curator());

create policy "questions_visitor_insert"
  on public.questions
  for insert
  to anon, authenticated
  with check (
    exists (
      select 1 from public.artworks a
      where a.id = artwork_id and a.approved = true
    )
  );

-- Trigger per updated_at automatico
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_artworks_updated_at on public.artworks;
create trigger trg_artworks_updated_at
  before update on public.artworks
  for each row execute function public.set_updated_at();

drop trigger if exists trg_cards_updated_at on public.cards;
create trigger trg_cards_updated_at
  before update on public.cards
  for each row execute function public.set_updated_at();

-- 5. Bucket Storage pubblico per le immagini delle opere
insert into storage.buckets (id, name, public)
values ('artwork-images', 'artwork-images', true)
on conflict (id) do update set public = true;

create policy "artwork_images_public_read"
  on storage.objects
  for select
  to public
  using (bucket_id = 'artwork-images');

create policy "artwork_images_curator_upload"
  on storage.objects
  for insert
  to authenticated
  with check (bucket_id = 'artwork-images' and public.is_curator());

create policy "artwork_images_curator_update"
  on storage.objects
  for update
  to authenticated
  using (bucket_id = 'artwork-images' and public.is_curator())
  with check (bucket_id = 'artwork-images' and public.is_curator());

create policy "artwork_images_curator_delete"
  on storage.objects
  for delete
  to authenticated
  using (bucket_id = 'artwork-images' and public.is_curator());
