-- Equipment-Bedarf und Rang an der Uebung, Merkmale am Flow
-- (docs/superpowers/specs/2026-12-09-ein-trainingssystem-design.md, Abschnitte 6.1 bis 6.3).
--
-- Plan und Flows sollen nach dem Equipment des Mitglieds gebaut werden. Dafuer
-- sagt jede Uebung, was sie braucht (equipment_bedarf; leer = Eigengewicht), und
-- bekommt einen Rang (plan_rang, klein = bevorzugt), der die Sortierung nach UUID
-- ersetzt. Flows bekommen Art, Schwerpunkt, belastete Bereiche, Equipment und Dauer.
--
-- Default fuer equipment_bedarf ist {studio}: ein unbekannter Bedarf wird Heim-Profilen
-- nie angeboten. Erst der Katalogimport setzt den echten Bedarf. plan_rang 100 liegt
-- hinter allen im Katalog gepflegten Raengen. Die Flow-Spalten sind leer, bis der
-- Flow-Import sie fuellt (art und dauer_min null, Listen leer); es gibt keinen Backfill.
-- Flow-Equipment kennt kein 'studio': Flows laufen ohne Geraete.
-- Keine neue Policy: die Spalten erben die Lesezugriffe von exercises und flows.

alter table public.exercises
  add column equipment_bedarf text[] not null default '{studio}',
  add column plan_rang int not null default 100;

alter table public.exercises
  add constraint exercises_equipment_bedarf_werte
    check (equipment_bedarf <@ array['studio', 'kurzhantel', 'kettlebell', 'miniband', 'bank']::text[]),
  add constraint exercises_plan_rang_bereich
    check (plan_rang between 1 and 999);

alter table public.flows
  add column art text,
  add column fokus text[] not null default '{}',
  add column bereiche text[] not null default '{}',
  add column equipment text[] not null default '{}',
  add column dauer_min int;

alter table public.flows
  add constraint flows_art_wert
    check (art is null or art in ('kraft', 'hiit', 'cardio', 'core', 'mobility')),
  add constraint flows_fokus_werte
    check (fokus <@ array['brust', 'ruecken', 'schultern', 'arme', 'po', 'beine', 'bauch']::text[]),
  add constraint flows_fokus_hoechstens_zwei
    check (cardinality(fokus) <= 2),
  add constraint flows_bereiche_werte
    check (bereiche <@ array['knie', 'huefte', 'unterer_ruecken', 'schulter', 'ellenbogen_handgelenk']::text[]),
  add constraint flows_equipment_werte
    check (equipment <@ array['kurzhantel', 'kettlebell', 'miniband', 'bank']::text[]),
  add constraint flows_dauer_min_positiv
    check (dauer_min is null or dauer_min > 0);
