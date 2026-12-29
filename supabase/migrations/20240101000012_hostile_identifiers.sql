create table public.hostile_identifiers (
  id bigint primary key,
  "first name" text not null,
  "c,d" int not null unique,
  "a.b" int,
  "g'h" text,
  "e:f" jsonb
);

create table public."k:ids" (
  id bigint primary key,
  "parent id" bigint not null references public.hostile_identifiers (id),
  "p q" text not null
);
