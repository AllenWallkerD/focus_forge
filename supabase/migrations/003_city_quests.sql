-- 003: City quests — track quest completion and claims per user

CREATE TABLE IF NOT EXISTS city_quests (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
  quest_id TEXT NOT NULL,
  completed BOOLEAN DEFAULT FALSE,
  claimed BOOLEAN DEFAULT FALSE,
  completed_at TIMESTAMPTZ,
  claimed_at TIMESTAMPTZ,
  UNIQUE(user_id, quest_id)
);

CREATE INDEX IF NOT EXISTS idx_city_quests_user ON city_quests(user_id);

-- RLS
ALTER TABLE city_quests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own quests"
  ON city_quests FOR ALL USING (auth.uid() = user_id);
