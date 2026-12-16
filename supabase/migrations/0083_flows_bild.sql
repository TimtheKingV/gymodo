-- Titelbild am Flow: Speicherpfad im Bucket instruction-videos (Stufe 3 des Flow-Regals).
--
-- Die Bilder liegen neben den Katalogvideos im Ordner des Gymtavo-Studios
-- (<studio_id>/flow-bilder/<flow-key>.jpg), weil die Lese-Policy auf storage.objects
-- am ersten Pfadabschnitt haengt (storage_studio_id, 0020/0047). Die API signiert
-- den Pfad wie bei den Uebungsvideos; die Spalte haelt nur den Pfad.
-- Leer, bis der Flow-Import die Spalte fuellt; kein Backfill, keine neue Policy
-- (die Spalte erbt die Lesezugriffe von flows).

alter table public.flows add column bild_pfad text;
