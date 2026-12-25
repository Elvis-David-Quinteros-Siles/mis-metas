create table goals (
    id              uuid primary key,
    user_id         uuid    not null references users (id) on delete cascade,
    text            text    not null check (char_length(text) between 1 and 120),
    day_part        text    not null check (day_part in ('MORNING', 'AFTERNOON', 'NIGHT', 'ANYTIME')),
    cue             text    check (char_length(cue) <= 120),
    why             text    check (char_length(why) <= 300),
    minimal_version text    check (char_length(minimal_version) <= 120),
    -- La Fase 6 crea media_files y agrega la referencia.
    photo_id        uuid,
    created_on      date    not null,
    deleted_at      timestamptz,
    revision        integer not null
);

create index goals_cambios on goals (user_id, revision);
create index goals_borradas on goals (deleted_at) where deleted_at is not null;

create table goal_schedules (
    goal_id        uuid     not null references goals (id) on delete cascade,
    effective_from date     not null,
    days_mask      smallint not null check (days_mask between 0 and 127),
    primary key (goal_id, effective_from)
);

create table check_ins (
    id         uuid primary key,
    goal_id    uuid    not null references goals (id) on delete cascade,
    user_id    uuid    not null references users (id) on delete cascade,
    local_date date    not null,
    status     text    not null check (status in ('DONE', 'MINIMAL', 'NONE')),
    revision   integer not null,
    unique (goal_id, local_date)
);

create index check_ins_cambios on check_ins (user_id, revision);
