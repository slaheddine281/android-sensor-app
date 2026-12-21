-- ==============================================================================
-- STEPQUEST — SCHÉMA SUPABASE POSTGRESQL (MODULE EXERCICES & GAMIFICATION)
-- ==============================================================================
-- Compatible avec supabase_schema.sql (public.profiles, public.is_admin,
-- public.handle_updated_at).
-- À exécuter dans : Dashboard Supabase > SQL Editor > New query > Run.
-- ==============================================================================

-- 1. JOURNAL IMMUABLE DES SESSIONS (synchronisation hors-ligne idempotente)
CREATE TABLE IF NOT EXISTS public.exercise_sessions (
    id UUID PRIMARY KEY, -- UUID généré sur l'appareil (ON CONFLICT DO NOTHING)
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN (
        'guardianBalance',
        'squatTower',
        'sitUpRocket',
        'jumpingJacks',
        'freezeRun',
        'slowMoMaster',
        'rhythmDance',
        'plankStatue',
        'wallSit',
        'simonSays',
        'bossBattle'
    )),
    difficulty SMALLINT NOT NULL CHECK (difficulty BETWEEN 1 AND 5),
    started_at TIMESTAMPTZ NOT NULL,
    session_local_date DATE NOT NULL, -- date locale de l'utilisateur pour les séries
    duration_ms INTEGER NOT NULL CHECK (duration_ms > 0),
    score INTEGER NOT NULL CHECK (score >= 0),
    primary_metric NUMERIC(10,2) NOT NULL DEFAULT 0,
    stars SMALLINT NOT NULL CHECK (stars BETWEEN 0 AND 3),
    xp_earned INTEGER NOT NULL CHECK (xp_earned >= 0 AND xp_earned <= 250),
    flagged_cheat_count INTEGER NOT NULL DEFAULT 0 CHECK (flagged_cheat_count >= 0),
    cheat_duration_ms INTEGER NOT NULL DEFAULT 0 CHECK (cheat_duration_ms >= 0),
    is_valid BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. BONUS DAILY MIX (idempotent : 1 seul bonus par utilisateur et par jour local)
CREATE TABLE IF NOT EXISTS public.daily_mix_claims (
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    mix_date DATE NOT NULL,
    exercise_types TEXT[] NOT NULL CHECK (array_length(exercise_types, 1) = 3),
    bonus_xp INTEGER NOT NULL DEFAULT 75 CHECK (bonus_xp > 0 AND bonus_xp <= 100),
    claimed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, mix_date)
);

-- 3. PROGRESSION GLOBALE PAR UTILISATEUR (calculée par trigger/RPC serveur)
CREATE TABLE IF NOT EXISTS public.exercise_progress (
    user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    total_xp INTEGER NOT NULL DEFAULT 0 CHECK (total_xp >= 0),
    level INTEGER NOT NULL DEFAULT 1 CHECK (level >= 1),
    total_sessions INTEGER NOT NULL DEFAULT 0 CHECK (total_sessions >= 0),
    current_streak INTEGER NOT NULL DEFAULT 0 CHECK (current_streak >= 0),
    best_streak INTEGER NOT NULL DEFAULT 0 CHECK (best_streak >= 0),
    last_active_date DATE,
    unlocked_badge_ids TEXT[] NOT NULL DEFAULT '{}',
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. STATISTIQUES & DIFFICULTÉ ADAPTATIVE PAR EXERCICE
CREATE TABLE IF NOT EXISTS public.exercise_stats (
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN (
        'guardianBalance',
        'squatTower',
        'sitUpRocket',
        'jumpingJacks',
        'freezeRun',
        'slowMoMaster',
        'rhythmDance',
        'plankStatue',
        'wallSit',
        'simonSays',
        'bossBattle'
    )),
    current_difficulty SMALLINT NOT NULL DEFAULT 1 CHECK (current_difficulty BETWEEN 1 AND 5),
    consecutive_three_stars SMALLINT NOT NULL DEFAULT 0,
    consecutive_low_stars SMALLINT NOT NULL DEFAULT 0,
    best_score INTEGER NOT NULL DEFAULT 0,
    best_stars SMALLINT NOT NULL DEFAULT 0 CHECK (best_stars BETWEEN 0 AND 3),
    sessions_count INTEGER NOT NULL DEFAULT 0,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, exercise_type)
);

-- 5. FANTÔMES DES MEILLEURES SESSIONS (points échantillonnés 1 Hz : [{t, s}, ...])
CREATE TABLE IF NOT EXISTS public.exercise_ghosts (
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN (
        'guardianBalance',
        'squatTower',
        'sitUpRocket',
        'jumpingJacks',
        'freezeRun',
        'slowMoMaster',
        'rhythmDance',
        'plankStatue',
        'wallSit',
        'simonSays',
        'bossBattle'
    )),
    difficulty SMALLINT NOT NULL CHECK (difficulty BETWEEN 1 AND 5),
    total_score INTEGER NOT NULL CHECK (total_score >= 0),
    duration_ms INTEGER NOT NULL CHECK (duration_ms > 0),
    checkpoints JSONB NOT NULL DEFAULT '[]'::jsonb,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, exercise_type, difficulty)
);

-- 6. INDEX DE PERFORMANCE
CREATE INDEX IF NOT EXISTS idx_exercise_sessions_user_time
    ON public.exercise_sessions(user_id, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_exercise_sessions_user_local_date
    ON public.exercise_sessions(user_id, session_local_date DESC);
CREATE INDEX IF NOT EXISTS idx_exercise_sessions_user_type
    ON public.exercise_sessions(user_id, exercise_type);

-- 7. CALCUL DE NIVEAU DEPUIS L'XP CUMULÉE (L2=100, L3=300, L4=600, L5=1000...)
CREATE OR REPLACE FUNCTION public.compute_level_from_xp(p_xp INTEGER)
RETURNS INTEGER AS $$
BEGIN
    RETURN GREATEST(1, FLOOR((1 + SQRT(1 + 0.08 * GREATEST(0, p_xp))) / 2)::INTEGER);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- 8. RECALCUL DES SÉRIES DEPUIS TOUTES LES DATES LOCALES DISTINCTES
-- Permet aux synchronisations hors-ligne tardives de compter correctement.
CREATE OR REPLACE FUNCTION public.recalculate_user_streaks(
    p_user_id UUID,
    OUT o_current_streak INTEGER,
    OUT o_best_streak INTEGER,
    OUT o_last_active_date DATE
) AS $$
DECLARE
    v_day DATE;
    v_prev_day DATE;
    v_run INTEGER := 0;
BEGIN
    o_current_streak := 0;
    o_best_streak := 0;
    o_last_active_date := NULL;
    v_prev_day := NULL;

    FOR v_day IN
        SELECT DISTINCT session_local_date
          FROM public.exercise_sessions
         WHERE user_id = p_user_id
           AND is_valid = TRUE
         ORDER BY session_local_date ASC
    LOOP
        IF v_prev_day IS NULL THEN
            v_run := 1;
        ELSIF v_day = v_prev_day + 1 THEN
            v_run := v_run + 1;
        ELSE
            v_run := 1;
        END IF;

        IF v_run > o_best_streak THEN
            o_best_streak := v_run;
        END IF;

        v_prev_day := v_day;
        o_last_active_date := v_day;
    END LOOP;

    o_current_streak := v_run;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- 9. RECALCUL ATOMIQUE DE L'XP TOTALE (sessions + Daily Mix) & PROFILES.LEVEL
CREATE OR REPLACE FUNCTION public.refresh_user_progress(p_user_id UUID)
RETURNS VOID AS $$
DECLARE
    v_session_xp INTEGER;
    v_mix_xp INTEGER;
    v_total_xp INTEGER;
    v_level INTEGER;
    v_sessions INTEGER;
    v_current_streak INTEGER;
    v_best_streak INTEGER;
    v_last_active_date DATE;
BEGIN
    INSERT INTO public.exercise_progress (user_id)
    VALUES (p_user_id)
    ON CONFLICT (user_id) DO NOTHING;

    PERFORM 1
       FROM public.exercise_progress
      WHERE user_id = p_user_id
      FOR UPDATE;

    SELECT COALESCE(SUM(xp_earned), 0), COUNT(*)
      INTO v_session_xp, v_sessions
      FROM public.exercise_sessions
     WHERE user_id = p_user_id
       AND is_valid = TRUE;

    SELECT COALESCE(SUM(bonus_xp), 0)
      INTO v_mix_xp
      FROM public.daily_mix_claims
     WHERE user_id = p_user_id;

    v_total_xp := v_session_xp + v_mix_xp;
    v_level := public.compute_level_from_xp(v_total_xp);

    SELECT r.o_current_streak, r.o_best_streak, r.o_last_active_date
      INTO v_current_streak, v_best_streak, v_last_active_date
      FROM public.recalculate_user_streaks(p_user_id) AS r;

    UPDATE public.exercise_progress
       SET total_xp = v_total_xp,
           level = GREATEST(level, v_level),
           total_sessions = v_sessions,
           current_streak = v_current_streak,
           best_streak = GREATEST(best_streak, v_best_streak),
           last_active_date = v_last_active_date,
           updated_at = NOW()
     WHERE user_id = p_user_id;

    -- Met à jour public.profiles.level SANS JAMAIS le diminuer
    UPDATE public.profiles
       SET level = GREATEST(level, v_level)
     WHERE id = p_user_id
       AND GREATEST(level, v_level) IS DISTINCT FROM level;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 10. TRIGGER : MET À JOUR XP, NIVEAU, SÉRIES, STATS & PROFILES.LEVEL
CREATE OR REPLACE FUNCTION public.apply_exercise_session()
RETURNS TRIGGER AS $$
DECLARE
    v_diff SMALLINT;
    v_consec_3 SMALLINT;
    v_consec_low SMALLINT;
BEGIN
    IF NOT NEW.is_valid THEN
        RETURN NEW;
    END IF;

    PERFORM public.refresh_user_progress(NEW.user_id);

    -- Statistiques & difficulté adaptative par exercice
    INSERT INTO public.exercise_stats (user_id, exercise_type)
    VALUES (NEW.user_id, NEW.exercise_type)
    ON CONFLICT (user_id, exercise_type) DO NOTHING;

    SELECT current_difficulty, consecutive_three_stars, consecutive_low_stars
      INTO v_diff, v_consec_3, v_consec_low
      FROM public.exercise_stats
     WHERE user_id = NEW.user_id
       AND exercise_type = NEW.exercise_type
     FOR UPDATE;

    IF NEW.stars = 3 THEN
        v_consec_3 := v_consec_3 + 1;
        v_consec_low := 0;
        IF v_consec_3 >= 2 THEN
            v_diff := LEAST(5, v_diff + 1);
            v_consec_3 := 0;
        END IF;
    ELSIF NEW.stars <= 1 THEN
        v_consec_low := v_consec_low + 1;
        v_consec_3 := 0;
        IF v_consec_low >= 2 THEN
            v_diff := GREATEST(1, v_diff - 1);
            v_consec_low := 0;
        END IF;
    ELSE
        v_consec_3 := 0;
        v_consec_low := 0;
    END IF;

    UPDATE public.exercise_stats
       SET current_difficulty = v_diff,
           consecutive_three_stars = v_consec_3,
           consecutive_low_stars = v_consec_low,
           best_score = GREATEST(best_score, NEW.score),
           best_stars = GREATEST(best_stars, NEW.stars),
           sessions_count = sessions_count + 1,
           updated_at = NOW()
     WHERE user_id = NEW.user_id
       AND exercise_type = NEW.exercise_type;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_exercise_session_inserted ON public.exercise_sessions;
CREATE TRIGGER on_exercise_session_inserted
    AFTER INSERT ON public.exercise_sessions
    FOR EACH ROW EXECUTE FUNCTION public.apply_exercise_session();

-- 11. RPC : RÉCLAMATION IDEMPOTENTE DU BONUS DAILY MIX (+75 XP)
CREATE OR REPLACE FUNCTION public.claim_daily_mix_bonus(
    p_mix_date DATE,
    p_exercise_types TEXT[]
)
RETURNS BOOLEAN AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_matched INTEGER;
    v_inserted INTEGER := 0;
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentification requise';
    END IF;

    IF array_length(p_exercise_types, 1) IS DISTINCT FROM 3 THEN
        RETURN FALSE;
    END IF;

    -- Vérifie qu'au moins 3 sessions valides distinctes correspondent à ce Daily Mix
    SELECT COUNT(DISTINCT exercise_type)
      INTO v_matched
      FROM public.exercise_sessions
     WHERE user_id = v_uid
       AND session_local_date = p_mix_date
       AND is_valid = TRUE
       AND exercise_type = ANY(p_exercise_types);

    IF v_matched < 3 THEN
        RETURN FALSE;
    END IF;

    INSERT INTO public.daily_mix_claims (user_id, mix_date, exercise_types, bonus_xp)
    VALUES (v_uid, p_mix_date, p_exercise_types, 75)
    ON CONFLICT (user_id, mix_date) DO NOTHING;

    GET DIAGNOSTICS v_inserted = ROW_COUNT;

    IF v_inserted > 0 THEN
        PERFORM public.refresh_user_progress(v_uid);
        RETURN TRUE;
    END IF;

    RETURN FALSE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 12. RPC : FUSION ATOMIQUE DES BADGES DÉBLOQUÉS (sans écrasement multi-appareils)
CREATE OR REPLACE FUNCTION public.merge_unlocked_badges(p_badge_ids TEXT[])
RETURNS TEXT[] AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_merged TEXT[];
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentification requise';
    END IF;

    INSERT INTO public.exercise_progress (user_id, unlocked_badge_ids)
    VALUES (
        v_uid,
        ARRAY(
            SELECT DISTINCT b
              FROM unnest(COALESCE(p_badge_ids, '{}')) AS b
             WHERE b IS NOT NULL AND length(trim(b)) > 0
             ORDER BY b
        )
    )
    ON CONFLICT (user_id) DO UPDATE
       SET unlocked_badge_ids = ARRAY(
               SELECT DISTINCT b
                 FROM unnest(
                     COALESCE(public.exercise_progress.unlocked_badge_ids, '{}') ||
                     COALESCE(p_badge_ids, '{}')
                 ) AS b
                WHERE b IS NOT NULL AND length(trim(b)) > 0
                ORDER BY b
           ),
           updated_at = NOW()
    RETURNING unlocked_badge_ids INTO v_merged;

    RETURN v_merged;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 13. RPC : MISE À JOUR MONOTONE DU FANTÔME (ne régresse jamais)
CREATE OR REPLACE FUNCTION public.upsert_best_ghost(
    p_exercise_type TEXT,
    p_difficulty SMALLINT,
    p_total_score INTEGER,
    p_duration_ms INTEGER,
    p_checkpoints JSONB
)
RETURNS VOID AS $$
DECLARE
    v_uid UUID := auth.uid();
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentification requise';
    END IF;

    INSERT INTO public.exercise_ghosts (
        user_id, exercise_type, difficulty, total_score, duration_ms, checkpoints, recorded_at
    )
    VALUES (
        v_uid, p_exercise_type, p_difficulty, p_total_score, p_duration_ms, p_checkpoints, NOW()
    )
    ON CONFLICT (user_id, exercise_type, difficulty) DO UPDATE
       SET total_score = EXCLUDED.total_score,
           duration_ms = EXCLUDED.duration_ms,
           checkpoints = EXCLUDED.checkpoints,
           recorded_at = NOW()
     WHERE EXCLUDED.total_score > public.exercise_ghosts.total_score;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 14. SÉCURITÉ AU NIVEAU DES LIGNES (RLS)
ALTER TABLE public.exercise_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_mix_claims ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exercise_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exercise_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exercise_ghosts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Lecture sessions personnelles ou admin" ON public.exercise_sessions;
CREATE POLICY "Lecture sessions personnelles ou admin"
    ON public.exercise_sessions FOR SELECT
    USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Insertion sessions personnelles" ON public.exercise_sessions;
CREATE POLICY "Insertion sessions personnelles"
    ON public.exercise_sessions FOR INSERT
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Lecture Daily Mix personnel ou admin" ON public.daily_mix_claims;
CREATE POLICY "Lecture Daily Mix personnel ou admin"
    ON public.daily_mix_claims FOR SELECT
    USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Lecture progression personnelle ou admin" ON public.exercise_progress;
CREATE POLICY "Lecture progression personnelle ou admin"
    ON public.exercise_progress FOR SELECT
    USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Lecture stats personnelles ou admin" ON public.exercise_stats;
CREATE POLICY "Lecture stats personnelles ou admin"
    ON public.exercise_stats FOR SELECT
    USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Lecture fantomes personnels ou admin" ON public.exercise_ghosts;
CREATE POLICY "Lecture fantomes personnels ou admin"
    ON public.exercise_ghosts FOR SELECT
    USING (auth.uid() = user_id OR public.is_admin());
