-- Sin fila, la persona usa los horarios por defecto.
create table reminder_settings (
    user_id         uuid    primary key references users (id) on delete cascade,
    morning_time    time    not null,
    morning_enabled boolean not null,
    evening_time    time    not null,
    evening_enabled boolean not null,
    revision        integer not null
);
