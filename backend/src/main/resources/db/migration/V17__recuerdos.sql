-- Tablas nuevas: la imagen anterior sigue funcionando.
create table letters (
    user_id    uuid    not null references users (id) on delete cascade,
    id         uuid    not null,
    text       text    not null check (char_length(text) <= 2000),
    written_on date    not null,
    open_on    date    not null,
    opened_on  date,
    removed    boolean not null default false,
    revision   integer not null,
    primary key (user_id, id),
    constraint letters_texto check (removed = (text = '')),
    constraint letters_fechas check (open_on > written_on and opened_on >= open_on)
);
create index letters_cambios on letters (user_id, revision);

create table wins (
    user_id  uuid    not null references users (id) on delete cascade,
    id       uuid    not null,
    text     text    not null check (char_length(text) <= 200),
    on_date  date    not null,
    removed  boolean not null default false,
    revision integer not null,
    primary key (user_id, id),
    constraint wins_texto check (removed = (text = ''))
);
create index wins_cambios on wins (user_id, revision);

alter table applied_operations
    drop constraint applied_operations_entity_type_check,
    add constraint applied_operations_entity_type_check
        check (entity_type in
            ('GOAL', 'CHECK_IN', 'REMINDERS', 'REST_DAY', 'REWARD', 'CHALLENGE', 'AREA',
             'PROJECT', 'PROJECT_STEP', 'TASK', 'SPECIAL_DATE', 'DAY_FOCUS',
             'DAY_NOTE', 'MONTH_REVIEW', 'LETTER', 'WIN'));
