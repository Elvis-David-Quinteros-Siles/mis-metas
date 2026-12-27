-- Todo admite nulo o tiene un valor por defecto: la imagen anterior sigue funcionando.
alter table goals
    add column target           smallint check (target between 2 and 999),
    add column unit             text     check (char_length(unit) <= 20),
    add column duration_minutes smallint check (duration_minutes between 1 and 180),
    add column important        boolean  not null default false,
    -- Cantidad o duración, pero no ambas (S-67).
    add constraint goals_medida check (num_nonnulls(target, duration_minutes) <= 1),
    add constraint goals_unidad check (unit is null or target is not null);

alter table check_ins
    add column amount smallint not null default 0 check (amount between 0 and 999),
    add column target smallint check (target between 2 and 999);
