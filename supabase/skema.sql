-- Skema database aplikasi jurnal ilmiah terbuka.
-- Jalankan SEKALI di Supabase: Dashboard > SQL Editor > New query > tempel seluruh isi file ini > Run.
-- Aman dijalankan ulang: objek yang sudah ada diganti.

create extension if not exists pg_trgm with schema extensions;

-- ===================== TABEL =====================

create table if not exists public.profil (
  id uuid primary key references auth.users on delete cascade,
  nama text not null default '',
  kategori text not null default 'umum' check (kategori in ('mahasiswa', 'sma', 'umum')),
  instansi text not null default '',
  peran text not null default 'penulis' check (peran in ('penulis', 'reviewer', 'admin')),
  dibuat timestamptz not null default now()
);

create table if not exists public.naskah (
  id uuid primary key default gen_random_uuid(),
  penulis_id uuid not null default auth.uid() references public.profil on delete cascade,
  judul text not null default '',
  bidang text not null default 'Lainnya',
  jenjang text not null default 'umum' check (jenjang in ('mahasiswa', 'sma', 'umum')),
  kata_kunci text not null default '',
  bagian jsonb not null default '{}'::jsonb,
  status text not null default 'draf' check (status in ('draf', 'review', 'revisi', 'terbit', 'ditolak')),
  kemiripan numeric,
  dicek_pada timestamptz,
  putaran int not null default 1,
  reviewer_id uuid references public.profil on delete set null,
  catatan_reviewer text,
  penulis_nama text,
  dibuat timestamptz not null default now(),
  diubah timestamptz not null default now(),
  terbit_pada timestamptz
);
create index if not exists naskah_penulis_idx on public.naskah (penulis_id);
create index if not exists naskah_status_idx on public.naskah (status);

-- Riwayat penulisan: setiap simpan otomatis dicatat. Inilah bukti bahwa naskah ditulis bertahap.
create table if not exists public.naskah_versi (
  id bigint generated always as identity primary key,
  naskah_id uuid not null references public.naskah on delete cascade,
  bagian text not null,
  isi text not null default '',
  panjang int not null default 0,
  selisih int not null default 0,
  tempelan boolean not null default false,
  dibuat timestamptz not null default now()
);
create index if not exists naskah_versi_idx on public.naskah_versi (naskah_id, dibuat);

create table if not exists public.review (
  id bigint generated always as identity primary key,
  naskah_id uuid not null references public.naskah on delete cascade,
  reviewer_id uuid not null default auth.uid() references public.profil on delete cascade,
  putaran int not null,
  skor jsonb not null default '{}'::jsonb,
  catatan text not null default '',
  keputusan text not null check (keputusan in ('terima', 'minor', 'mayor', 'tolak')),
  turnitin numeric,
  dibuat timestamptz not null default now()
);

-- ===================== FUNGSI BANTU =====================

create or replace function public.peran_saya() returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select peran from public.profil where id = auth.uid()), 'tamu');
$$;

-- Profil dibuat otomatis saat pengguna mendaftar, dari data yang dikirim aplikasi.
create or replace function public.buat_profil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profil (id, nama, kategori, instansi)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'nama', ''),
    case when new.raw_user_meta_data->>'kategori' in ('mahasiswa', 'sma', 'umum')
         then new.raw_user_meta_data->>'kategori' else 'umum' end,
    coalesce(new.raw_user_meta_data->>'instansi', '')
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists saat_daftar on auth.users;
create trigger saat_daftar after insert on auth.users
  for each row execute function public.buat_profil();

-- Pengguna tidak boleh menaikkan perannya sendiri.
create or replace function public.jaga_peran() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.peran is distinct from old.peran and public.peran_saya() <> 'admin'
     and current_user not in ('postgres', 'service_role', 'supabase_admin') then
    raise exception 'Peran hanya bisa diubah admin';
  end if;
  return new;
end $$;

drop trigger if exists jaga_peran on public.profil;
create trigger jaga_peran before update on public.profil
  for each row execute function public.jaga_peran();

-- Waktu ubah hanya bergeser bila isi naskah berubah (bukan saat dicek atau direview).
create or replace function public.tandai_ubah() returns trigger
language plpgsql as $$
begin
  if new.bagian is distinct from old.bagian or new.judul is distinct from old.judul then
    new.diubah := now();
  end if;
  return new;
end $$;

drop trigger if exists tandai_ubah on public.naskah;
create trigger tandai_ubah before update on public.naskah
  for each row execute function public.tandai_ubah();

-- ===================== ATURAN AKSES (RLS) =====================

alter table public.profil enable row level security;
alter table public.naskah enable row level security;
alter table public.naskah_versi enable row level security;
alter table public.review enable row level security;

drop policy if exists profil_baca on public.profil;
create policy profil_baca on public.profil for select to authenticated
  using (id = auth.uid() or public.peran_saya() = 'admin');

drop policy if exists profil_ubah on public.profil;
create policy profil_ubah on public.profil for update to authenticated
  using (id = auth.uid() or public.peran_saya() = 'admin');

-- Naskah terbit bisa dibaca siapa saja, termasuk tanpa login (pencari literatur).
drop policy if exists naskah_baca on public.naskah;
create policy naskah_baca on public.naskah for select to anon, authenticated
  using (
    status = 'terbit'
    or penulis_id = auth.uid()
    or (public.peran_saya() in ('reviewer', 'admin') and status in ('review', 'revisi', 'ditolak'))
  );

drop policy if exists naskah_buat on public.naskah;
create policy naskah_buat on public.naskah for insert to authenticated
  with check (penulis_id = auth.uid() and status = 'draf');

-- Penulis hanya bisa mengubah naskah draf/revisi; pindah status lewat fungsi di bawah.
drop policy if exists naskah_ubah on public.naskah;
create policy naskah_ubah on public.naskah for update to authenticated
  using (penulis_id = auth.uid() and status in ('draf', 'revisi'))
  with check (penulis_id = auth.uid() and status in ('draf', 'revisi'));

drop policy if exists naskah_hapus on public.naskah;
create policy naskah_hapus on public.naskah for delete to authenticated
  using (penulis_id = auth.uid() and status = 'draf');

drop policy if exists versi_baca on public.naskah_versi;
create policy versi_baca on public.naskah_versi for select to authenticated
  using (exists (select 1 from public.naskah n where n.id = naskah_id and n.penulis_id = auth.uid()));

drop policy if exists versi_tulis on public.naskah_versi;
create policy versi_tulis on public.naskah_versi for insert to authenticated
  with check (exists (select 1 from public.naskah n where n.id = naskah_id
                      and n.penulis_id = auth.uid() and n.status in ('draf', 'revisi')));

drop policy if exists review_baca on public.review;
create policy review_baca on public.review for select to authenticated
  using (reviewer_id = auth.uid() or public.peran_saya() = 'admin');

-- ===================== FUNGSI ALUR KERJA =====================

-- Cek kemiripan internal: setiap paragraf dibandingkan dengan paragraf naskah lain
-- yang sudah dikirim/terbit (pg_trgm). Paragraf kutipan (diawali tanda kutip atau >) dan
-- daftar pustaka tidak dihitung. Hasil: persen kata yang berada di paragraf mirip.
create or replace function public.cek_kemiripan(p_naskah uuid) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare
  n public.naskah;
  r record;
  b_judul text;
  b_skor real;
  kata int;
  total int := 0;
  mirip int := 0;
  persen numeric;
  temuan jsonb := '[]'::jsonb;
begin
  select * into n from public.naskah where id = p_naskah;
  if n.id is null then raise exception 'Naskah tidak ditemukan'; end if;
  if n.penulis_id <> auth.uid() and public.peran_saya() not in ('reviewer', 'admin') then
    raise exception 'Tidak berhak memeriksa naskah ini';
  end if;

  for r in
    select b.k as bagian, trim(p) as par
    from jsonb_each_text(n.bagian) as b(k, v),
         unnest(regexp_split_to_array(b.v, E'\\n+')) as p
    where b.k <> 'pustaka' and length(trim(p)) >= 60
  loop
    kata := coalesce(array_length(regexp_split_to_array(r.par, E'\\s+'), 1), 0);
    if left(r.par, 1) in ('"', '“', '>') then
      continue;
    end if;
    total := total + kata;
    b_judul := null;
    b_skor := null;
    select o.judul, similarity(r.par, trim(op))
      into b_judul, b_skor
    from public.naskah o,
         jsonb_each_text(o.bagian) as ob(k2, v2),
         unnest(regexp_split_to_array(ob.v2, E'\\n+')) as op
    where o.id <> n.id and o.status <> 'draf' and ob.k2 <> 'pustaka'
      and length(trim(op)) >= 60 and r.par % trim(op)
    order by 2 desc
    limit 1;
    if b_skor is not null and b_skor >= 0.5 then
      mirip := mirip + kata;
      temuan := temuan || jsonb_build_object(
        'bagian', r.bagian, 'kutipan', left(r.par, 180),
        'sumber', b_judul, 'skor', round((b_skor * 100)::numeric));
    end if;
  end loop;

  persen := case when total = 0 then 0 else round(mirip * 100.0 / total, 1) end;
  if n.penulis_id = auth.uid() then
    update public.naskah set kemiripan = persen, dicek_pada = now() where id = n.id;
  end if;
  return jsonb_build_object('persen', persen, 'kata', total, 'temuan', temuan);
end $$;

create or replace function public.kirim_naskah(p_naskah uuid, p_pernyataan boolean) returns void
language plpgsql security definer set search_path = public as $$
declare n public.naskah;
begin
  if not coalesce(p_pernyataan, false) then raise exception 'Centang pernyataan keaslian dulu'; end if;
  select * into n from public.naskah where id = p_naskah and penulis_id = auth.uid();
  if n.id is null then raise exception 'Naskah tidak ditemukan'; end if;
  if n.status not in ('draf', 'revisi') then raise exception 'Naskah sedang diproses'; end if;
  if n.dicek_pada is null or n.dicek_pada < n.diubah then
    raise exception 'Jalankan cek keaslian setelah perubahan terakhir';
  end if;
  if n.kemiripan >= 20 then raise exception 'Kemiripan harus di bawah 20%%'; end if;
  update public.naskah set
    status = 'review',
    putaran = case when n.status = 'revisi' then n.putaran + 1 else n.putaran end
  where id = n.id;
end $$;

-- Reviewer mengambil naskah dari antrean. Naskah revisi kembali ke reviewer yang sama.
create or replace function public.ambil_naskah(p_naskah uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if public.peran_saya() not in ('reviewer', 'admin') then raise exception 'Khusus reviewer'; end if;
  update public.naskah set reviewer_id = auth.uid()
  where id = p_naskah and status = 'review' and (reviewer_id is null or reviewer_id = auth.uid());
  if not found then raise exception 'Naskah sudah diambil reviewer lain'; end if;
end $$;

create or replace function public.putuskan(
  p_naskah uuid, p_skor jsonb, p_catatan text, p_keputusan text, p_turnitin numeric
) returns void
language plpgsql security definer set search_path = public as $$
declare n public.naskah;
begin
  select * into n from public.naskah where id = p_naskah;
  if n.id is null or n.status <> 'review' or n.reviewer_id is distinct from auth.uid() then
    raise exception 'Naskah ini bukan antrean Anda';
  end if;
  insert into public.review (naskah_id, reviewer_id, putaran, skor, catatan, keputusan, turnitin)
  values (n.id, auth.uid(), n.putaran, coalesce(p_skor, '{}'::jsonb), coalesce(p_catatan, ''), p_keputusan, p_turnitin);
  if p_keputusan = 'terima' then
    update public.naskah set status = 'terbit', terbit_pada = now(), catatan_reviewer = p_catatan,
      penulis_nama = (select nama from public.profil where id = n.penulis_id)
    where id = n.id;
  elsif p_keputusan = 'tolak' then
    update public.naskah set status = 'ditolak', catatan_reviewer = p_catatan where id = n.id;
  else
    update public.naskah set status = 'revisi', catatan_reviewer = p_catatan where id = n.id;
  end if;
end $$;

-- Ringkasan riwayat penulisan, untuk penulis dan reviewer (tanpa isi tulisan).
create or replace function public.statistik_penulisan(p_naskah uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare n public.naskah; hasil jsonb;
begin
  select * into n from public.naskah where id = p_naskah;
  if n.id is null or (n.penulis_id <> auth.uid() and public.peran_saya() not in ('reviewer', 'admin')) then
    raise exception 'Tidak berhak';
  end if;
  select jsonb_build_object(
    'versi', count(*),
    'sesi', count(distinct date_trunc('hour', dibuat)),
    'hari', count(distinct dibuat::date),
    'tempelan', count(*) filter (where tempelan)
  ) into hasil from public.naskah_versi where naskah_id = p_naskah;
  return hasil;
end $$;

grant execute on function public.cek_kemiripan(uuid) to authenticated;
grant execute on function public.kirim_naskah(uuid, boolean) to authenticated;
grant execute on function public.ambil_naskah(uuid) to authenticated;
grant execute on function public.putuskan(uuid, jsonb, text, text, numeric) to authenticated;
grant execute on function public.statistik_penulisan(uuid) to authenticated;

-- ===================== MENJADIKAN SESEORANG REVIEWER =====================
-- Setelah dosen/guru mendaftar di aplikasi, jalankan (ganti emailnya):
--   update public.profil set peran = 'reviewer'
--   where id = (select id from auth.users where email = 'dosen@kampus.ac.id');
-- Untuk admin, ganti 'reviewer' dengan 'admin'.
