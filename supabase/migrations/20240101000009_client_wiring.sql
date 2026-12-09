-- Lets the supabase package integration tests see what a request carried when
-- it reached the services, to check how SupabaseClient wires them together.

-- The headers and the JWT claims a request reached PostgREST with.
create function public.request_headers()
returns jsonb as $$
  select current_setting('request.headers', true)::jsonb;
$$ language sql stable;

create function public.request_claims()
returns jsonb as $$
  select current_setting('request.jwt.claims', true)::jsonb;
$$ language sql stable;

grant execute on function public.request_headers(), public.request_claims()
  to anon, authenticated, service_role;

-- A user may only upload to `<user id>/<iat>` and join the private realtime
-- topic `client-wiring:<user id>:<iat>`, where `iat` is the issue time of the access token
-- the request carries, so a test can tell which token a service received.
create policy "client wiring uploads carry the issue time of the token"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'client-wiring'
  and name = auth.uid()::text || '/' || (auth.jwt() ->> 'iat')
);

create policy "client wiring topics carry the issue time of the token"
on realtime.messages for select to authenticated
using (
  realtime.topic() = 'client-wiring:' || auth.uid()::text || ':'
    || (auth.jwt() ->> 'iat')
);
