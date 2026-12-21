-- A float8 column, to check that a whole floating point number reaches a
-- postgres changes callback as a double.
alter table public.todos add column if not exists estimate double precision;
