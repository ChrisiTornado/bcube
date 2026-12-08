-- "Mein Cube": each user's light setting, and every change to it. The changes are what the
-- recommendations (master's thesis) learn from; they keep the values, not the person's details.
CREATE TABLE light_profiles (
    user_id     bigint PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
    brightness  integer NOT NULL,
    mode        character varying(10) NOT NULL,
    color_tem   integer NOT NULL,
    color_r     integer NOT NULL,
    color_g     integer NOT NULL,
    color_b     integer NOT NULL,
    scene       character varying(20) NOT NULL,
    updated_at  timestamp(6) with time zone NOT NULL
);

CREATE TABLE light_profile_changes (
    id          bigserial PRIMARY KEY,
    user_id     bigint NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    brightness  integer NOT NULL,
    mode        character varying(10) NOT NULL,
    color_tem   integer NOT NULL,
    color_r     integer NOT NULL,
    color_g     integer NOT NULL,
    color_b     integer NOT NULL,
    scene       character varying(20) NOT NULL,
    source      character varying(10) NOT NULL,
    changed_at  timestamp(6) with time zone NOT NULL
);
CREATE INDEX light_profile_changes_user ON light_profile_changes (user_id, changed_at);
