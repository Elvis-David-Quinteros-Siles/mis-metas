-- Columnas opcionales y tablas nuevas: la imagen anterior sigue funcionando.
alter table check_ins
    add column reason      text check (reason in ('NO_TIME', 'TIRED', 'HEALTH', 'FORGOT', 'OTHER')),
    add column reason_text text check (char_length(reason_text) <= 120),
    add column done_hour   smallint check (done_hour between 0 and 23);

-- La imagen anterior puede desmarcar un día y dejar el motivo o la hora: por eso la
-- regla entre columnas vive en el servidor, que los ignora al leer.

create table day_notes (
    user_id    uuid    not null references users (id) on delete cascade,
    local_date date    not null,
    text       text    not null check (char_length(text) <= 500),
    mood       text    check (mood in ('RADIANT', 'HAPPY', 'CALM', 'TIRED', 'TOUGH')),
    revision   integer not null,
    primary key (user_id, local_date)
);
create index day_notes_cambios on day_notes (user_id, revision);

create table month_reviews (
    user_id  uuid    not null references users (id) on delete cascade,
    month    date    not null check (extract(day from month) = 1),
    helped   text    not null check (char_length(helped) <= 500),
    change   text    not null check (char_length(change) <= 500),
    revision integer not null,
    primary key (user_id, month)
);
create index month_reviews_cambios on month_reviews (user_id, revision);

alter table applied_operations
    drop constraint applied_operations_entity_type_check,
    add constraint applied_operations_entity_type_check
        check (entity_type in
            ('GOAL', 'CHECK_IN', 'REMINDERS', 'REST_DAY', 'REWARD', 'CHALLENGE', 'AREA',
             'PROJECT', 'PROJECT_STEP', 'TASK', 'SPECIAL_DATE', 'DAY_FOCUS',
             'DAY_NOTE', 'MONTH_REVIEW'));
