-- The per-user limits (lib/limits.ts) count the user's own rows by created_at and cost_usd.
-- With update and delete on every column, a user could zero those values or delete rows
-- through PostgREST and get unlimited extractions. The app only inserts rows and updates the
-- review fields (saveCorrection); it never deletes documents. Start from nothing (Supabase's
-- default privileges also gave truncate, trigger and references) and grant just that.

revoke all on public.documents from authenticated;
grant select, insert on public.documents to authenticated;
grant update (correction, issues, status, corrected_at) on public.documents to authenticated;

drop policy "own documents: delete" on public.documents;
