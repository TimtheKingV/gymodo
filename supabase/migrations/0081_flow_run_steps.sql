-- Kamera-Messwerte je Schritt eines Flow-Laufs (Spec Flow-Zaehlung 5.5).
-- Jede Zeile haelt Uebung, Katalogschluessel und Arbeitsdauer zum Zeitpunkt des Laufs fest
-- (Flows werden neu eingespielt, und flow_steps ist nur nach Position geschluesselt). Diesen
-- Schnappschuss schreibt der Server aus flow_steps/exercises, nicht die App; exercise_key ist
-- null bei Studio-Uebungen ohne Katalogschluessel und bei Schritten ohne Verweis.
-- Genau einer der beiden Werte ist gesetzt; ein Schritt ohne Messwert hat keine Zeile
-- (keine 0), damit "nicht gemessen" und "nichts geschafft" unterscheidbar bleiben.
-- Das Mitglied schreibt selbst; erneutes Senden ist idempotent ueber (run_id, position)
-- (upsert ignoreDuplicates), wie flow_runs ueber die id.

create table public.flow_run_steps (
  run_id         uuid not null references public.flow_runs (id) on delete cascade,
  position       int  not null check (position >= 1),
  exercise_id    uuid references public.exercises (id) on delete set null,
  exercise_key   text,
  work_s         int  not null check (work_s > 0),
  wiederholungen int  check (wiederholungen >= 0),
  gehalten_s     int  check (gehalten_s >= 0),
  primary key (run_id, position),
  constraint genau_ein_messwert check ((wiederholungen is null) <> (gehalten_s is null))
);

-- Fuer "on delete set null" beim Loeschen einer Uebung.
create index flow_run_steps_exercise_idx on public.flow_run_steps (exercise_id);

alter table public.flow_run_steps enable row level security;
alter table public.flow_run_steps force  row level security;

-- Nur Zeilen zu eigenen Laeufen; flow_runs ist selbst auf user_id = auth.uid() beschraenkt.
create policy flow_run_steps_select_own on public.flow_run_steps
  for select to authenticated using (
    exists (
      select 1 from public.flow_runs r
      where r.id = flow_run_steps.run_id
        and r.user_id = (select auth.uid())
    )
  );

create policy flow_run_steps_insert_own on public.flow_run_steps
  for insert to authenticated with check (
    exists (
      select 1 from public.flow_runs r
      where r.id = flow_run_steps.run_id
        and r.user_id = (select auth.uid())
    )
  );

-- Rechte auf das Noetige beschraenken (Muster 0078).
revoke all on public.flow_run_steps from anon;
revoke all on public.flow_run_steps from public;
revoke all on public.flow_run_steps from authenticated;
grant select, insert on public.flow_run_steps to authenticated;
