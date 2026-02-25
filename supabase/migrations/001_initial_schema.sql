-- FocusForge initial database schema
-- Run this in the Supabase SQL editor to set up all tables.

-- ============================================================
-- Profiles (extends Supabase auth.users)
-- ============================================================
CREATE TABLE profiles (
  id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  avatar_url TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Auto-create a profile row when a new user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
BEGIN
  INSERT INTO public.profiles (id, username)
  VALUES (new.id, new.raw_user_meta_data->>'username');
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================
-- Focus Sessions
-- ============================================================
CREATE TABLE sessions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('pomodoro', 'custom', 'deep_work')),
  duration_minutes INT NOT NULL,
  completed BOOLEAN DEFAULT FALSE,
  xp_earned INT DEFAULT 0,
  building_rewarded TEXT,
  started_at TIMESTAMPTZ NOT NULL,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_sessions_user ON sessions(user_id);

-- ============================================================
-- Cities
-- ============================================================
CREATE TABLE cities (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE UNIQUE NOT NULL,
  name TEXT DEFAULT 'My City',
  level INT DEFAULT 1,
  total_xp INT DEFAULT 0,
  grid_data JSONB DEFAULT '[]',
  last_active_at TIMESTAMPTZ DEFAULT NOW(),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Auto-create a city when a profile is created
CREATE OR REPLACE FUNCTION public.handle_new_profile()
RETURNS trigger AS $$
BEGIN
  INSERT INTO public.cities (user_id) VALUES (new.id);
  INSERT INTO public.streaks (user_id) VALUES (new.id);
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_profile_created
  AFTER INSERT ON profiles
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_profile();

-- ============================================================
-- Buildings
-- ============================================================
CREATE TABLE buildings (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  city_id UUID REFERENCES cities(id) ON DELETE CASCADE NOT NULL,
  type TEXT NOT NULL,
  grid_x INT NOT NULL,
  grid_y INT NOT NULL,
  health INT DEFAULT 100,
  placed_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_buildings_city ON buildings(city_id);

-- ============================================================
-- Streaks
-- ============================================================
CREATE TABLE streaks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE UNIQUE NOT NULL,
  current_streak INT DEFAULT 0,
  longest_streak INT DEFAULT 0,
  last_focus_date DATE,
  streak_shields INT DEFAULT 0
);

-- ============================================================
-- Friendships
-- ============================================================
CREATE TABLE friendships (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
  friend_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'accepted')),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, friend_id)
);

-- ============================================================
-- Leaderboard (materialized view, refresh daily via cron)
-- ============================================================
CREATE MATERIALIZED VIEW IF NOT EXISTS leaderboard AS
  SELECT
    p.id,
    p.username,
    p.avatar_url,
    c.total_xp,
    c.level,
    c.name AS city_name,
    s.current_streak,
    COUNT(sess.id) AS total_sessions,
    COALESCE(SUM(sess.duration_minutes), 0) AS total_focus_minutes
  FROM profiles p
  JOIN cities c ON c.user_id = p.id
  JOIN streaks s ON s.user_id = p.id
  LEFT JOIN sessions sess ON sess.user_id = p.id AND sess.completed = true
  GROUP BY p.id, p.username, p.avatar_url,
           c.total_xp, c.level, c.name, s.current_streak;

-- ============================================================
-- RPC: Look up email by username (used for login)
-- ============================================================
CREATE OR REPLACE FUNCTION get_email_by_username(input_username TEXT)
RETURNS TEXT AS $$
  SELECT email FROM auth.users
  WHERE id = (SELECT id FROM profiles WHERE username = input_username)
  LIMIT 1;
$$ LANGUAGE sql SECURITY DEFINER;

-- ============================================================
-- RPC: Add XP to a user's city
-- ============================================================
CREATE OR REPLACE FUNCTION add_xp(p_user_id UUID, p_xp INT)
RETURNS void AS $$
DECLARE
  current_xp INT;
  current_level INT;
  new_xp INT;
  new_level INT;
BEGIN
  SELECT total_xp, level INTO current_xp, current_level
  FROM cities WHERE user_id = p_user_id;

  new_xp := current_xp + p_xp;
  new_level := current_level;

  -- Level up: each level costs level * 500 XP
  WHILE new_xp >= new_level * 500 LOOP
    new_xp := new_xp - new_level * 500;
    new_level := new_level + 1;
  END LOOP;

  UPDATE cities
  SET total_xp = new_xp,
      level = new_level,
      last_active_at = NOW()
  WHERE user_id = p_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- Row Level Security
-- ============================================================
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE cities ENABLE ROW LEVEL SECURITY;
ALTER TABLE buildings ENABLE ROW LEVEL SECURITY;
ALTER TABLE streaks ENABLE ROW LEVEL SECURITY;
ALTER TABLE friendships ENABLE ROW LEVEL SECURITY;

-- Profiles: users can read all profiles, update only their own
CREATE POLICY "Profiles are viewable by everyone"
  ON profiles FOR SELECT USING (true);
CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE USING (auth.uid() = id);

-- Sessions: users can only access their own
CREATE POLICY "Users can manage own sessions"
  ON sessions FOR ALL USING (auth.uid() = user_id);

-- Cities: users can read all cities (for leaderboard), update own
CREATE POLICY "Cities are viewable by everyone"
  ON cities FOR SELECT USING (true);
CREATE POLICY "Users can update own city"
  ON cities FOR UPDATE USING (auth.uid() = user_id);

-- Buildings: read all (for visiting friend cities), insert/update own city
CREATE POLICY "Buildings are viewable by everyone"
  ON buildings FOR SELECT USING (true);
CREATE POLICY "Users can manage buildings in own city"
  ON buildings FOR INSERT
  WITH CHECK (city_id IN (SELECT id FROM cities WHERE user_id = auth.uid()));
CREATE POLICY "Users can update buildings in own city"
  ON buildings FOR UPDATE
  USING (city_id IN (SELECT id FROM cities WHERE user_id = auth.uid()));

-- Streaks: own only
CREATE POLICY "Users can manage own streaks"
  ON streaks FOR ALL USING (auth.uid() = user_id);

-- Friendships: involved parties only
CREATE POLICY "Users can view own friendships"
  ON friendships FOR SELECT
  USING (auth.uid() = user_id OR auth.uid() = friend_id);
CREATE POLICY "Users can create friendships"
  ON friendships FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update friendships they received"
  ON friendships FOR UPDATE USING (auth.uid() = friend_id);
