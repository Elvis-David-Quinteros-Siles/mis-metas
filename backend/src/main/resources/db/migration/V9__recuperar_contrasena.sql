-- RF-24: un código por cuenta. Pedir otro lo reemplaza y usarlo lo borra.
create table password_resets (
    user_id         uuid        primary key references users (id) on delete cascade,
    code_hash       text        not null,
    expires_at      timestamptz not null,
    failed_attempts smallint    not null default 0
);

create index password_resets_vencidos on password_resets (expires_at);
