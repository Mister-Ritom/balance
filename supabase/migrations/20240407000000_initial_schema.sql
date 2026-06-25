-- Initial Schema Migration

-- 1. Create Profiles Table
CREATE TABLE IF NOT EXISTS public.profiles (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  currency TEXT NOT NULL DEFAULT 'USD',
  balance_cents BIGINT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Create Transactions Table
CREATE TABLE IF NOT EXISTS public.transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  amount_cents BIGINT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  category TEXT NOT NULL,
  merchant TEXT,
  occurred_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  items JSONB DEFAULT '[]'::jsonb,
  metadata JSONB DEFAULT '{}'::jsonb,
  source TEXT NOT NULL CHECK (source IN ('manual', 'receipt', 'voice')),
  client_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT unique_user_client_id UNIQUE (user_id, client_id)
);

-- 3. Create Budgets Table
CREATE TABLE IF NOT EXISTS public.budgets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  category TEXT NOT NULL,
  month DATE NOT NULL,
  limit_cents BIGINT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT unique_user_month_category UNIQUE (user_id, month, category)
);

-- 4. Enable RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;

-- 5. RLS Policies
CREATE POLICY "Users can view own profile" ON public.profiles FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can update own profile" ON public.profiles FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can view own transactions" ON public.transactions FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own transactions" ON public.transactions FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own transactions" ON public.transactions FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete own transactions" ON public.transactions FOR DELETE USING (auth.uid() = user_id);

CREATE POLICY "Users can view own budgets" ON public.budgets FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own budgets" ON public.budgets FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own budgets" ON public.budgets FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete own budgets" ON public.budgets FOR DELETE USING (auth.uid() = user_id);

-- 6. Indexes
CREATE INDEX IF NOT EXISTS idx_transactions_user_occurred_at ON public.transactions (user_id, occurred_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_user_updated_at ON public.transactions (user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_budgets_user_month ON public.budgets (user_id, month);

-- 7. Trigger for Profile Creation
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (user_id)
  VALUES (new.id);
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 8. RPC: apply_transaction
DROP FUNCTION IF EXISTS public.apply_transaction(TEXT, BIGINT, TEXT, TEXT, TIMESTAMPTZ, TEXT, JSONB, JSONB, TEXT);

CREATE OR REPLACE FUNCTION public.apply_transaction(
  p_client_id TEXT,
  p_amount_cents BIGINT,
  p_type TEXT,
  p_category TEXT,
  p_occurred_at TIMESTAMPTZ,
  p_merchant TEXT DEFAULT NULL,
  p_items JSONB DEFAULT '[]'::jsonb,
  p_metadata JSONB DEFAULT '{}'::jsonb,
  p_source TEXT DEFAULT 'manual'
) RETURNS JSONB AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_transaction_id UUID;
  v_balance_delta BIGINT;
BEGIN
  -- Idempotency check: if client_id already exists for this user, return existing record
  SELECT id INTO v_transaction_id FROM public.transactions 
  WHERE user_id = v_user_id AND client_id = p_client_id;
  
  IF v_transaction_id IS NOT NULL THEN
    RETURN jsonb_build_object('status', 'already_exists', 'id', v_transaction_id);
  END IF;

  -- Calculate balance delta
  IF p_type = 'income' THEN
    v_balance_delta := p_amount_cents;
  ELSE
    v_balance_delta := -p_amount_cents;
  END IF;

  -- Perform atomic update
  INSERT INTO public.transactions (
    user_id, amount_cents, type, category, merchant, occurred_at, items, metadata, source, client_id
  ) VALUES (
    v_user_id, p_amount_cents, p_type, p_category, p_merchant, p_occurred_at, p_items, p_metadata, p_source, p_client_id
  ) RETURNING id INTO v_transaction_id;

  UPDATE public.profiles 
  SET balance_cents = balance_cents + v_balance_delta,
      updated_at = NOW()
  WHERE user_id = v_user_id;

  RETURN jsonb_build_object('status', 'success', 'id', v_transaction_id);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
