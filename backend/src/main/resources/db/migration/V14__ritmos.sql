-- Todo admite nulo o tiene un valor por defecto: la imagen anterior sigue funcionando.
-- Una meta de veces por semana lleva los siete días, para que la app 13 la entienda.
alter table goal_schedules
    add column weekly_times smallint,
    add constraint goal_schedules_semana
        check (weekly_times is null or (weekly_times between 1 and 6 and days_mask = 127));

alter table goals
    add column quitting boolean not null default false,
    add column ramp_to smallint,
    add column ramp_by smallint check (ramp_by >= 1),
    add column ramp_since date,
    add constraint goals_subida
        check (num_nulls(ramp_to, ramp_by, ramp_since) in (0, 3));
