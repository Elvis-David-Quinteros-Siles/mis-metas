-- Todo es nuevo: la imagen anterior sigue funcionando.

-- Días cumplidos de metas ya eliminadas, para que la planta no se encoja (S-65).
create table account_gardens (
    user_id     uuid    primary key references users (id) on delete cascade,
    purged_days integer not null check (purged_days >= 0),
    revision    integer not null
);

create table challenges (
    id         uuid     primary key,
    goal_id    uuid     not null references goals (id) on delete cascade,
    user_id    uuid     not null references users (id) on delete cascade,
    days       smallint not null check (days in (21, 30)),
    started_on date     not null,
    ended_on   date     check (ended_on >= started_on),
    ending     text     check (ending in ('FINISHED', 'LEFT')),
    revision   integer  not null,
    constraint challenges_final check ((ended_on is null) = (ending is null))
);
create index challenges_cambios on challenges (user_id, revision);
-- Un solo reto activo por meta (RF-19.4).
create unique index challenges_activo on challenges (goal_id) where ended_on is null;

create table rewards (
    id           uuid     primary key,
    goal_id      uuid     not null references goals (id) on delete cascade,
    user_id      uuid     not null references users (id) on delete cascade,
    milestone    smallint check (milestone in (7, 30, 100)),
    challenge_id uuid     unique references challenges (id) on delete cascade,
    text         text     not null check (char_length(text) <= 120),
    enjoyed_on   date,
    removed      boolean  not null default false,
    revision     integer  not null,
    unique (goal_id, milestone),
    constraint rewards_de_uno check (num_nonnulls(milestone, challenge_id) = 1),
    constraint rewards_texto check (removed = (text = ''))
);
create index rewards_cambios on rewards (user_id, revision);

alter table applied_operations
    drop constraint applied_operations_entity_type_check,
    add constraint applied_operations_entity_type_check
        check (entity_type in ('GOAL', 'CHECK_IN', 'REMINDERS', 'REST_DAY', 'REWARD', 'CHALLENGE'));
