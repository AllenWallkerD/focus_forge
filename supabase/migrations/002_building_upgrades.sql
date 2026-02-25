-- 002: Building upgrades — add level column and upgraded_at timestamp

ALTER TABLE buildings ADD COLUMN IF NOT EXISTS level INT DEFAULT 1;
ALTER TABLE buildings ADD COLUMN IF NOT EXISTS upgraded_at TIMESTAMPTZ;

-- Index for querying by level (useful for quests/milestones later)
CREATE INDEX IF NOT EXISTS idx_buildings_level ON buildings(city_id, level);

-- RPC: Spend XP to upgrade a building.
-- Deducts xp_cost from the city's total_xp (allows negative xp temporarily,
-- caller is expected to check beforehand).
-- Returns true if the upgrade succeeded.
CREATE OR REPLACE FUNCTION spend_xp(
  p_user_id UUID,
  p_building_id UUID,
  p_xp_cost INT
)
RETURNS BOOLEAN AS $$
DECLARE
  v_city_id UUID;
  v_current_xp INT;
  v_current_level INT;
  v_building_level INT;
BEGIN
  -- Get the user's city
  SELECT id, total_xp INTO v_city_id, v_current_xp
  FROM cities WHERE user_id = p_user_id;

  IF v_city_id IS NULL THEN
    RETURN FALSE;
  END IF;

  -- Check XP
  IF v_current_xp < p_xp_cost THEN
    RETURN FALSE;
  END IF;

  -- Get current building level
  SELECT level INTO v_building_level
  FROM buildings WHERE id = p_building_id AND city_id = v_city_id;

  IF v_building_level IS NULL OR v_building_level >= 5 THEN
    RETURN FALSE;
  END IF;

  -- Deduct XP
  UPDATE cities
  SET total_xp = total_xp - p_xp_cost
  WHERE id = v_city_id;

  -- Upgrade building
  UPDATE buildings
  SET level = level + 1,
      upgraded_at = NOW()
  WHERE id = p_building_id;

  RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Update RLS: users can delete buildings in own city (for decay)
CREATE POLICY "Users can delete buildings in own city"
  ON buildings FOR DELETE
  USING (city_id IN (SELECT id FROM cities WHERE user_id = auth.uid()));
