-- Todo admite nulo o tiene un valor por defecto: la imagen anterior sigue funcionando.
alter table goals
    add column restarted_on date check (restarted_on >= created_on);

alter table check_ins
    add column skipped boolean not null default false,
    add constraint check_ins_omitido check (not skipped or status = 'NONE');

create table rest_days (
    user_id    uuid    not null references users (id) on delete cascade,
    local_date date    not null,
    resting    boolean not null,
    revision   integer not null,
    primary key (user_id, local_date)
);

create index rest_days_cambios on rest_days (user_id, revision);

-- Un descanso no tiene id: se reconoce por su fecha.
alter table applied_operations
    alter column entity_id drop not null,
    add column entity_date date,
    drop constraint applied_operations_entity_type_check,
    add constraint applied_operations_entity_type_check
        check (entity_type in ('GOAL', 'CHECK_IN', 'REMINDERS', 'REST_DAY')),
    add constraint applied_operations_entidad check (num_nonnulls(entity_id, entity_date) = 1);
