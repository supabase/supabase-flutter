-- Columns named like the options PostgREST reads from the query string, for
-- the tests that filter on them.

create table public.reserved_column_names (
  id bigint primary key,
  "limit" int not null,
  "order" int not null
);
