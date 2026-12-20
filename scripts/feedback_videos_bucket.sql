-- À exécuter UNE FOIS dans l'éditeur SQL de Supabase pour autoriser les vidéos jointes aux retours.
-- Crée un bucket public « feedback-videos » (50 Mo max par fichier) ouvert en envoi et en lecture,
-- comme les autres tables du forum (l'app n'utilise pas Supabase Auth).
insert into storage.buckets (id, name, public, file_size_limit)
values ('feedback-videos', 'feedback-videos', true, 52428800)
on conflict (id) do nothing;

create policy "feedback videos read" on storage.objects
  for select using (bucket_id = 'feedback-videos');
create policy "feedback videos upload" on storage.objects
  for insert with check (bucket_id = 'feedback-videos');
