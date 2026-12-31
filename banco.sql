-- Super Manager: cole no SQL Editor do Supabase e toque em Run
create table if not exists public.docs (
  colecao text not null check (colecao in ('vagas','ranking')),
  id text not null,
  uid uuid not null default auth.uid(),
  data jsonb not null check (pg_column_size(data) < 4000),
  primary key (colecao, id)
);
alter table public.docs enable row level security;

create policy "todos leem" on public.docs for select to authenticated using (true);
create policy "cria o proprio" on public.docs for insert to authenticated
  with check (uid = auth.uid() and (colecao = 'vagas' or id = auth.uid()::text));
create policy "muda o proprio" on public.docs for update to authenticated
  using (uid = auth.uid()) with check (uid = auth.uid() and (colecao = 'vagas' or id = auth.uid()::text));
create policy "apaga o proprio" on public.docs for delete to authenticated using (uid = auth.uid());

grant select, insert, update, delete on public.docs to authenticated;
