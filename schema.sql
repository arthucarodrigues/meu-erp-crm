-- Execute em um projeto Supabase novo, pelo SQL Editor.
begin;

create type public.cargo_usuario as enum ('admin', 'vendedor', 'tecnico');
create type public.tipo_catalogo as enum ('produto', 'servico');
create type public.status_orcamento as enum ('rascunho', 'enviado', 'aprovado', 'recusado', 'cancelado');
create type public.status_ordem as enum ('aberta', 'em_andamento', 'concluida', 'cancelada');
create type public.tipo_lancamento as enum ('receita', 'despesa');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nome text not null default '',
  cargo public.cargo_usuario not null default 'vendedor',
  criado_em timestamptz not null default now()
);

create table public.clientes (
  id uuid primary key default gen_random_uuid(),
  nome text not null check (length(btrim(nome)) > 0),
  documento text,
  email text,
  telefone text,
  endereco text,
  criado_por uuid default auth.uid() references public.profiles(id) on delete set null,
  criado_em timestamptz not null default now()
);

create table public.produtos_servicos (
  id uuid primary key default gen_random_uuid(),
  nome text not null check (length(btrim(nome)) > 0),
  tipo public.tipo_catalogo not null,
  descricao text,
  preco numeric(14, 2) not null check (preco >= 0),
  ativo boolean not null default true,
  criado_em timestamptz not null default now()
);

create table public.orcamentos (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid not null references public.clientes(id),
  status public.status_orcamento not null default 'rascunho',
  valido_ate date,
  observacoes text,
  criado_por uuid default auth.uid() references public.profiles(id) on delete set null,
  criado_em timestamptz not null default now(),
  unique (id, cliente_id)
);

create table public.orcamento_itens (
  id uuid primary key default gen_random_uuid(),
  orcamento_id uuid not null references public.orcamentos(id) on delete cascade,
  produto_servico_id uuid references public.produtos_servicos(id) on delete set null,
  descricao text not null check (length(btrim(descricao)) > 0),
  quantidade numeric(12, 3) not null check (quantidade > 0),
  valor_unitario numeric(14, 2) not null check (valor_unitario >= 0),
  subtotal numeric(24, 2) generated always as (round(quantidade * valor_unitario, 2)) stored
);

create table public.ordens_servico (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid not null references public.clientes(id),
  orcamento_id uuid,
  tecnico_id uuid references public.profiles(id) on delete set null,
  descricao text not null check (length(btrim(descricao)) > 0),
  status public.status_ordem not null default 'aberta',
  agendada_para timestamptz,
  concluida_em timestamptz,
  criado_por uuid default auth.uid() references public.profiles(id) on delete set null,
  criado_em timestamptz not null default now(),
  foreign key (orcamento_id, cliente_id) references public.orcamentos(id, cliente_id)
);

create table public.lancamentos_financeiros (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid references public.clientes(id) on delete set null,
  ordem_servico_id uuid references public.ordens_servico(id) on delete set null,
  tipo public.tipo_lancamento not null,
  descricao text not null check (length(btrim(descricao)) > 0),
  valor numeric(14, 2) not null check (valor > 0),
  vencimento date not null,
  liquidado_em timestamptz,
  criado_por uuid default auth.uid() references public.profiles(id) on delete set null,
  criado_em timestamptz not null default now()
);

create index clientes_criado_por_idx on public.clientes (criado_por);
create index orcamentos_criado_por_idx on public.orcamentos (criado_por);
create index orcamentos_cliente_idx on public.orcamentos (cliente_id);
create index itens_orcamento_idx on public.orcamento_itens (orcamento_id);
create index itens_catalogo_idx on public.orcamento_itens (produto_servico_id);
create index ordens_criado_por_idx on public.ordens_servico (criado_por);
create index ordens_tecnico_cliente_idx on public.ordens_servico (tecnico_id, cliente_id);
create index ordens_cliente_idx on public.ordens_servico (cliente_id);
create index ordens_orcamento_idx on public.ordens_servico (orcamento_id, cliente_id);
create index financeiro_cliente_idx on public.lancamentos_financeiros (cliente_id);
create index financeiro_ordem_idx on public.lancamentos_financeiros (ordem_servico_id);
create index financeiro_criado_por_idx on public.lancamentos_financeiros (criado_por);

create schema if not exists erp_privado;
revoke all on schema erp_privado from public;
grant usage on schema erp_privado to authenticated;

-- O cargo inicial é fixado pelo banco. Metadados de cadastro só fornecem o nome.
create function erp_privado.criar_perfil()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, nome)
  values (new.id, left(coalesce(new.raw_user_meta_data ->> 'nome', ''), 120));
  return new;
end;
$$;

revoke all on function erp_privado.criar_perfil() from public;

create trigger criar_perfil_ao_cadastrar
after insert on auth.users
for each row execute function erp_privado.criar_perfil();

insert into public.profiles (id, nome)
select id, left(coalesce(raw_user_meta_data ->> 'nome', ''), 120)
from auth.users
on conflict (id) do nothing;

-- Evita recursão na política de profiles e consulta apenas o usuário da sessão.
create function erp_privado.cargo_atual()
returns public.cargo_usuario
language sql
stable
security definer
set search_path = ''
as $$
  select cargo from public.profiles where id = (select auth.uid());
$$;

revoke all on function erp_privado.cargo_atual() from public;
grant execute on function erp_privado.cargo_atual() to authenticated;

do $$
declare
  tabela text;
begin
  foreach tabela in array array[
    'profiles', 'clientes', 'produtos_servicos', 'orcamentos',
    'orcamento_itens', 'ordens_servico', 'lancamentos_financeiros'
  ]
  loop
    execute format('alter table public.%I enable row level security', tabela);
    execute format('revoke all on public.%I from public, anon, authenticated', tabela);
    execute format(
      'create policy admin_acesso on public.%I for all to authenticated
       using ((select erp_privado.cargo_atual()) = ''admin'')
       with check ((select erp_privado.cargo_atual()) = ''admin'')',
      tabela
    );

    if tabela <> 'profiles' then
      execute format('grant select, insert, update, delete on public.%I to authenticated', tabela);
    end if;
  end loop;
end;
$$;

grant select, update (nome, cargo) on public.profiles to authenticated;

create policy perfil_proprio on public.profiles
for select to authenticated using (id = (select auth.uid()));

create policy editar_nome_proprio on public.profiles
for update to authenticated
using (id = (select auth.uid()))
with check (id = (select auth.uid()) and cargo = (select erp_privado.cargo_atual()));

create policy consultar_catalogo on public.produtos_servicos
for select to authenticated
using (ativo and (select erp_privado.cargo_atual()) in ('vendedor', 'tecnico'));

create policy vendedor_clientes on public.clientes
for all to authenticated
using ((select erp_privado.cargo_atual()) = 'vendedor' and criado_por = (select auth.uid()))
with check ((select erp_privado.cargo_atual()) = 'vendedor' and criado_por = (select auth.uid()));

create policy vendedor_orcamentos on public.orcamentos
for all to authenticated
using ((select erp_privado.cargo_atual()) = 'vendedor' and criado_por = (select auth.uid()))
with check (
  (select erp_privado.cargo_atual()) = 'vendedor'
  and criado_por = (select auth.uid())
  and exists (select 1 from public.clientes c where c.id = orcamentos.cliente_id)
);

create policy vendedor_itens on public.orcamento_itens
for all to authenticated
using (
  (select erp_privado.cargo_atual()) = 'vendedor'
  and exists (select 1 from public.orcamentos o where o.id = orcamento_itens.orcamento_id)
)
with check (
  (select erp_privado.cargo_atual()) = 'vendedor'
  and exists (select 1 from public.orcamentos o where o.id = orcamento_itens.orcamento_id)
  and (
    produto_servico_id is null or exists (
      select 1 from public.produtos_servicos p where p.id = orcamento_itens.produto_servico_id
    )
  )
);

create policy tecnico_ordens_atribuidas on public.ordens_servico
for select to authenticated
using ((select erp_privado.cargo_atual()) = 'tecnico' and tecnico_id = (select auth.uid()));

-- Consulta a atribuição sem reentrar nas políticas que validam o cliente da ordem.
create function erp_privado.tecnico_atende_cliente(cliente uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select erp_privado.cargo_atual() = 'tecnico' and exists (
    select 1 from public.ordens_servico os
    where os.cliente_id = cliente and os.tecnico_id = (select auth.uid())
  );
$$;

revoke all on function erp_privado.tecnico_atende_cliente(uuid) from public;
grant execute on function erp_privado.tecnico_atende_cliente(uuid) to authenticated;

create policy tecnico_clientes_atribuidos on public.clientes
for select to authenticated
using (erp_privado.tecnico_atende_cliente(id));

create policy vendedor_consultar_ordens on public.ordens_servico
for select to authenticated
using ((select erp_privado.cargo_atual()) = 'vendedor' and criado_por = (select auth.uid()));

-- A atribuição de técnicos fica com o administrador. Vendedores mantêm ordens sem atribuição.
create policy vendedor_criar_ordens on public.ordens_servico
for insert to authenticated
with check (
  (select erp_privado.cargo_atual()) = 'vendedor'
  and criado_por = (select auth.uid()) and tecnico_id is null
  and exists (select 1 from public.clientes c where c.id = ordens_servico.cliente_id)
  and (orcamento_id is null or exists (
    select 1 from public.orcamentos o where o.id = ordens_servico.orcamento_id
  ))
);

create policy vendedor_editar_ordens on public.ordens_servico
for update to authenticated
using (
  (select erp_privado.cargo_atual()) = 'vendedor'
  and criado_por = (select auth.uid()) and tecnico_id is null
)
with check (
  (select erp_privado.cargo_atual()) = 'vendedor'
  and criado_por = (select auth.uid()) and tecnico_id is null
  and exists (select 1 from public.clientes c where c.id = ordens_servico.cliente_id)
  and (orcamento_id is null or exists (
    select 1 from public.orcamentos o where o.id = ordens_servico.orcamento_id
  ))
);

commit;
