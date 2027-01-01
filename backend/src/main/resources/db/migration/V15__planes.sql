-- Todo es nuevo: la imagen anterior sigue funcionando.
-- Las claves llevan la persona: un id ajeno no se distingue de uno nuevo.
create table projects (
    user_id     uuid    not null references users (id) on delete cascade,
    id          uuid    not null,
    name        text    not null check (char_length(name) <= 120),
    why         text    check (char_length(why) <= 300),
    -- Sin referencia: puede ser un área de la app, que no tiene fila.
    area_id     uuid,
    due_on      date,
    finished_on date,
    removed     boolean not null default false,
    revision    integer not null,
    primary key (user_id, id),
    constraint projects_nombre check (removed = (name = '')),
    constraint projects_porque check (not removed or why is null)
);
create index projects_cambios on projects (user_id, revision);

create table project_steps (
    user_id    uuid    not null,
    id         uuid    not null,
    project_id uuid    not null,
    text       text    not null check (char_length(text) <= 120),
    position   integer not null,
    planned_on date,
    done_on    date,
    removed    boolean not null default false,
    revision   integer not null,
    primary key (user_id, id),
    foreign key (user_id, project_id) references projects (user_id, id) on delete cascade,
    constraint project_steps_texto check (removed = (text = ''))
);
create index project_steps_cambios on project_steps (user_id, revision);
create index project_steps_de_una on project_steps (user_id, project_id);

create table tasks (
    user_id    uuid    not null references users (id) on delete cascade,
    id         uuid    not null,
    text       text    not null check (char_length(text) <= 120),
    planned_on date,
    done_on    date,
    removed    boolean not null default false,
    revision   integer not null,
    primary key (user_id, id),
    constraint tasks_texto check (removed = (text = ''))
);
create index tasks_cambios on tasks (user_id, revision);
-- Para la limpieza diaria (S-111).
create index tasks_hechas on tasks (done_on) where not removed;

create table special_dates (
    user_id       uuid     not null references users (id) on delete cascade,
    id            uuid     not null,
    name          text     not null check (char_length(name) <= 60),
    on_date       date     not null,
    yearly        boolean  not null,
    remind_before smallint check (remind_before in (0, 1, 7)),
    removed       boolean  not null default false,
    revision      integer  not null,
    primary key (user_id, id),
    constraint special_dates_nombre check (removed = (name = ''))
);
create index special_dates_cambios on special_dates (user_id, revision);

create table day_focus (
    user_id    uuid    not null references users (id) on delete cascade,
    local_date date    not null,
    item_ids   uuid[]  not null check (cardinality(item_ids) <= 3),
    revision   integer not null,
    primary key (user_id, local_date)
);
create index day_focus_cambios on day_focus (user_id, revision);

alter table applied_operations
    drop constraint applied_operations_entity_type_check,
    add constraint applied_operations_entity_type_check
        check (entity_type in
            ('GOAL', 'CHECK_IN', 'REMINDERS', 'REST_DAY', 'REWARD', 'CHALLENGE', 'AREA',
             'PROJECT', 'PROJECT_STEP', 'TASK', 'SPECIAL_DATE', 'DAY_FOCUS'));
