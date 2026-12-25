create table applied_operations (
    operation_id uuid        not null,
    user_id      uuid        not null references users (id) on delete cascade,
    entity_type  text        not null check (entity_type in ('GOAL', 'CHECK_IN', 'REMINDERS')),
    entity_id    uuid        not null,
    revision     integer     not null,
    applied_at   timestamptz not null,
    primary key (user_id, operation_id)
);

create index applied_operations_antiguas on applied_operations (applied_at);
