-- Run against the local stack: bun run db:test
-- Fails (ON_ERROR_STOP) if a signed-in user can rewrite usage columns or delete rows.
begin;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000000a1', 'grants-test@example.com');
insert into public.documents (id, user_id, file_path, media_type, status, cost_usd, created_at)
values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000a1',
        'x/doc.pdf', 'application/pdf', 'ok', 1.5, now());

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a1","role":"authenticated"}', true);

-- The upload insert (same columns as processUpload) and the review fields keep working.
insert into public.documents (id, file_path, media_type, status, review_reason, extraction, issues, attempts, cost_usd)
values (gen_random_uuid(), 'x/u.pdf', 'application/pdf', 'needs_review', 'uncertain_extraction', '{}', '[]', '[]', 0.02);

update public.documents set status = 'corrected', corrected_at = now(), correction = '{}', issues = '[]'
where id = '00000000-0000-0000-0000-0000000000d1';

do $$
begin
  begin
    update public.documents set cost_usd = 0 where id = '00000000-0000-0000-0000-0000000000d1';
    raise exception 'FAIL: cost_usd is writable';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.documents set created_at = '2000-01-01' where id = '00000000-0000-0000-0000-0000000000d1';
    raise exception 'FAIL: created_at is writable';
  exception when insufficient_privilege then null;
  end;
  begin
    delete from public.documents where id = '00000000-0000-0000-0000-0000000000d1';
    raise exception 'FAIL: delete is allowed';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.documents (file_path, media_type, status, cost_usd) values ('x/n.pdf', 'application/pdf', 'ok', -100);
    raise exception 'FAIL: negative cost_usd accepted';
  exception when check_violation then null;
  end;
  begin
    insert into public.documents (file_path, media_type, status, cost_usd) values ('x/nan.pdf', 'application/pdf', 'ok', 'NaN');
    raise exception 'FAIL: NaN cost_usd accepted';
  exception when check_violation then null;
  end;
  begin
    insert into public.documents (file_path, media_type, status, created_at) values ('x/o.pdf', 'application/pdf', 'ok', '2000-01-01');
    raise exception 'FAIL: created_at is insertable';
  exception when insufficient_privilege then null;
  end;
end $$;

select 'documents grants: ok' as result;
rollback;
