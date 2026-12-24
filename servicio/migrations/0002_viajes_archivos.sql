-- depósito privado: sin políticas, solo se entra con las direcciones temporales que da la función
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('viajes', 'viajes', false, 52428800, array['application/octet-stream']) on conflict (id) do nothing;
