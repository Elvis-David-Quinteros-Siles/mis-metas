create table media_files (
    id          uuid        primary key,
    -- Nulo cuando se borra la cuenta: la limpieza diaria todavía debe borrar el archivo.
    user_id     uuid        references users (id) on delete set null,
    storage_key text        not null unique,
    mime_type   text        not null,
    size_bytes  integer     not null,
    created_at  timestamptz not null
);

create index media_files_user_id on media_files (user_id);

alter table goals
    add constraint goals_photo_id_fkey foreign key (photo_id) references media_files (id);
create index goals_photo_id on goals (photo_id);
