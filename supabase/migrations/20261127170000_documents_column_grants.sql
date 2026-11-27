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
alter table public.documents add constraint documents_cost_usd_nonnegative check (cost_usd >= 0);

drop policy "own documents: delete" on public.documents;
