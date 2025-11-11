-- Crear tabla de perfiles (extensión de la tabla auth.users)
create table profiles (
  id uuid references auth.users on delete cascade primary key,
  username text unique,
  full_name text,
  avatar_url text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Crear tabla de productos
create table products (
  id uuid default uuid_generate_v4() primary key,
  title text not null,
  description text,
  price decimal(10,2) not null,
  seller_id uuid references auth.users not null,
  category text,
  condition text check (condition in ('new', 'like_new', 'good', 'fair')),
  images text[],
  location text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Crear tabla de chats
create table chats (
  id uuid default uuid_generate_v4() primary key,
  product_id uuid references products not null,
  buyer_id uuid references auth.users not null,
  seller_id uuid references auth.users not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Crear tabla de mensajes
create table messages (
  id uuid default uuid_generate_v4() primary key,
  chat_id uuid references chats not null,
  sender_id uuid references auth.users not null,
  content text not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Crear triggers para updated_at
create or replace function update_updated_at_column()
returns trigger as $$
begin
  new.updated_at = timezone('utc'::text, now());
  return new;
end;
$$ language plpgsql;

create trigger update_profiles_updated_at
  before update on profiles
  for each row
  execute procedure update_updated_at_column();

create trigger update_products_updated_at
  before update on products
  for each row
  execute procedure update_updated_at_column();

create trigger update_chats_updated_at
  before update on chats
  for each row
  execute procedure update_updated_at_column();

-- Políticas de seguridad (RLS)
alter table profiles enable row level security;
alter table products enable row level security;
alter table chats enable row level security;
alter table messages enable row level security;

-- Políticas para profiles
create policy "Usuarios pueden ver todos los perfiles"
  on profiles for select
  to authenticated
  using (true);

create policy "Usuarios pueden editar su propio perfil"
  on profiles for update
  to authenticated
  using (auth.uid() = id);

-- Políticas para productos
create policy "Cualquiera puede ver productos"
  on products for select
  to authenticated
  using (true);

create policy "Usuarios pueden crear productos"
  on products for insert
  to authenticated
  with check (auth.uid() = seller_id);

create policy "Vendedores pueden actualizar sus productos"
  on products for update
  to authenticated
  using (auth.uid() = seller_id);

-- Políticas para chats
create policy "Usuarios pueden ver sus chats"
  on chats for select
  to authenticated
  using (auth.uid() = buyer_id or auth.uid() = seller_id);

create policy "Usuarios pueden crear chats"
  on chats for insert
  to authenticated
  with check (auth.uid() = buyer_id);

-- Políticas para mensajes
create policy "Participantes pueden ver mensajes del chat"
  on messages for select
  to authenticated
  using (
    auth.uid() in (
      select buyer_id from chats where id = messages.chat_id
      union
      select seller_id from chats where id = messages.chat_id
    )
  );

create policy "Participantes pueden enviar mensajes"
  on messages for insert
  to authenticated
  with check (
    auth.uid() in (
      select buyer_id from chats where id = chat_id
      union
      select seller_id from chats where id = chat_id
    )
  );