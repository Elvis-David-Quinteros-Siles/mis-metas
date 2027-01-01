-- Todo admite nulo o tiene un valor por defecto: la imagen anterior sigue funcionando.
-- Las seis áreas de la app solo tienen fila si la persona las cambió o las quitó.
create table areas (
    user_id  uuid     not null references users (id) on delete cascade,
    id       uuid     not null,
    name     text     not null check (char_length(name) <= 30),
    style    smallint not null check (style between 0 and 11),
    removed  boolean  not null default false,
    revision integer  not null,
    primary key (user_id, id),
    constraint areas_nombre check (removed or name <> '')
);

create index areas_cambios on areas (user_id, revision);

-- Sin referencia: puede ser un área de la app, que no tiene fila.
alter table goals
    add column area_id uuid;

alter table applied_operations
    drop constraint applied_operations_entity_type_check,
    add constraint applied_operations_entity_type_check
        check (entity_type in
            ('GOAL', 'CHECK_IN', 'REMINDERS', 'REST_DAY', 'REWARD', 'CHALLENGE', 'AREA'));
