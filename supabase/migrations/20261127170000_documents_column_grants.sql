-- The per-user limits (lib/limits.ts) count the user's own rows by created_at and cost_usd.
-- With update and delete on every column, a user could zero those values or delete rows
-- through PostgREST and get unlimited extractions. The app only inserts rows and updates the
-- review fields (saveCorrection); it never deletes documents. Start from nothing (Supabase's
-- default privileges also gave truncate, trigger and references) and grant just that.

revoke all on public.documents from authenticated;
grant select on public.documents to authenticated;
-- Insert only the columns processUpload writes: user_id and created_at keep their defaults, and
-- a negative cost can't offset the daily spend.
grant insert (id, file_path, media_type, status, review_reason, extraction, issues, attempts, cost_usd)
  on public.documents to authenticated;
grant update (correction, issues, status, corrected_at) on public.documents to authenticated;
-- 'NaN' fits numeric(10,6) and Postgres sorts it above every number, so NaN >= 0 is true;
-- the upper bound (also the column's maximum) rejects it.
alter table public.documents add constraint documents_cost_usd_range check (cost_usd >= 0 and cost_usd < 10000);

drop policy "own documents: delete" on public.documents;
