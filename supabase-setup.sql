-- Jalankan di Supabase: SQL Editor > New query > Run

create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null,
  page_count int not null default 0,
  pdf_path text,
  created_at timestamptz not null default now()
);

create table if not exists public.document_pages (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references public.documents(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  page_no int not null,
  image_path text not null,
  width int,
  height int,
  created_at timestamptz not null default now()
);
create index if not exists document_pages_doc_idx on public.document_pages(document_id);

alter table public.documents enable row level security;
alter table public.document_pages enable row level security;

drop policy if exists "documents milik sendiri" on public.documents;
create policy "documents milik sendiri" on public.documents
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "pages milik sendiri" on public.document_pages;
create policy "pages milik sendiri" on public.document_pages
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Bucket privat untuk gambar dan PDF (maks 50 MB per file)
insert into storage.buckets (id, name, public, file_size_limit)
values ('scans', 'scans', false, 52428800)
on conflict (id) do nothing;

-- Tiap user hanya bisa akses folder miliknya: scans/<user_id>/...
drop policy if exists "scans select" on storage.objects;
drop policy if exists "scans insert" on storage.objects;
drop policy if exists "scans update" on storage.objects;
drop policy if exists "scans delete" on storage.objects;
create policy "scans select" on storage.objects for select to authenticated
  using (bucket_id = 'scans' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "scans insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'scans' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "scans update" on storage.objects for update to authenticated
  using (bucket_id = 'scans' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "scans delete" on storage.objects for delete to authenticated
  using (bucket_id = 'scans' and (storage.foldername(name))[1] = (select auth.uid())::text);
