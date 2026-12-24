-- Historique des positions GPS recueillies lors des connexions.
CREATE TABLE IF NOT EXISTS public.login_locations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    latitude DOUBLE PRECISION NOT NULL CHECK (latitude BETWEEN -90 AND 90),
    longitude DOUBLE PRECISION NOT NULL CHECK (longitude BETWEEN -180 AND 180),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_login_locations_user_created_at
    ON public.login_locations(user_id, created_at DESC);

ALTER TABLE public.login_locations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Lecture des positions de connexion personnelles"
    ON public.login_locations;
CREATE POLICY "Lecture des positions de connexion personnelles"
    ON public.login_locations
    FOR SELECT TO authenticated
    USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Insertion des positions de connexion personnelles"
    ON public.login_locations;
CREATE POLICY "Insertion des positions de connexion personnelles"
    ON public.login_locations
    FOR INSERT TO authenticated
    WITH CHECK (
        (SELECT auth.uid()) = user_id
        AND created_at <= NOW() + INTERVAL '1 minute'
        AND created_at >= NOW() - INTERVAL '1 minute'
    );

GRANT SELECT, INSERT ON public.login_locations TO authenticated;
