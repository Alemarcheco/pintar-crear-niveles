-- Nivelandia: niveles publicados en línea. Cada nivel recibe un número (id).
-- Pegar todo en Supabase > SQL Editor > Run. Se puede volver a ejecutar sin problema.

create table if not exists public.niveles (
  id bigint generated always as identity primary key,
  nombre text not null check (char_length(nombre) between 1 and 40),
  autor text check (autor is null or char_length(autor) <= 30),
  datos text not null check (char_length(datos) < 60000),
  jugadas integer not null default 0,
  creado timestamptz not null default now()
);

alter table public.niveles enable row level security;

drop policy if exists "Todos pueden ver niveles" on public.niveles;
create policy "Todos pueden ver niveles" on public.niveles
  for select to anon, authenticated using (true);

-- Se puede publicar, pero no cambiar ni borrar niveles de otros.
drop policy if exists "Todos pueden publicar" on public.niveles;
create policy "Todos pueden publicar" on public.niveles
  for insert to anon, authenticated with check (jugadas = 0);

grant select, insert on public.niveles to anon, authenticated;
grant usage, select on all sequences in schema public to anon, authenticated;

-- Contador de veces que se jugó un nivel.
create or replace function public.sumar_jugada(nid bigint)
returns void
language sql
security definer
set search_path = public
as $$
  update public.niveles set jugadas = jugadas + 1 where id = nid;
$$;

revoke all on function public.sumar_jugada(bigint) from public;
grant execute on function public.sumar_jugada(bigint) to anon, authenticated;
