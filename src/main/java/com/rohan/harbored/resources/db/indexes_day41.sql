-- =====================================================================
-- STEP 1: BEFORE INDEXING — Capture baseline query plans
-- =====================================================================
EXPLAIN ANALYZE
SELECT *
FROM listings l
WHERE LOWER(l.city) = 'noida'
  AND l.price_per_month BETWEEN 8000 AND 18000
ORDER BY l.created_at DESC
LIMIT 10;

EXPLAIN ANALYZE
SELECT *
FROM listings l
WHERE LOWER(l.city) = 'noida'
  AND l.price_per_month <= 15000
  AND NOT EXISTS (
      SELECT 1
      FROM bookings b
      WHERE b.listing_id = l.id
        AND b.status = 'CONFIRMED'
        AND b.start_date < DATE '2027-02-01'
        AND b.end_date > DATE '2026-12-01'
  )
ORDER BY l.created_at DESC
LIMIT 10;

-- =====================================================================
-- STEP 2: CREATE INDEXES (Functional + Composite B-Tree Indexes)
-- =====================================================================
-- Functional index matching ListingSpecification's LOWER(root.get("city"))
CREATE INDEX IF NOT EXISTS idx_listings_lower_city_price
    ON listings (LOWER(city), price_per_month);

-- Standalone price index for searches without a city filter
CREATE INDEX IF NOT EXISTS idx_listings_price
    ON listings (price_per_month);

-- Composite index matching ListingSpecification's NOT EXISTS date-overlap subquery
CREATE INDEX IF NOT EXISTS idx_bookings_listing_status_dates
    ON bookings (listing_id, status, start_date, end_date);

-- Refresh PostgreSQL planner statistics
ANALYZE listings;
ANALYZE bookings;

-- =====================================================================
-- STEP 3: AFTER INDEXING — Re-run and compare query plans
-- =====================================================================
EXPLAIN ANALYZE
SELECT *
FROM listings l
WHERE LOWER(l.city) = 'noida'
  AND l.price_per_month BETWEEN 8000 AND 18000
ORDER BY l.created_at DESC
LIMIT 10;

EXPLAIN ANALYZE
SELECT *
FROM listings l
WHERE LOWER(l.city) = 'noida'
  AND l.price_per_month <= 15000
  AND NOT EXISTS (
      SELECT 1
      FROM bookings b
      WHERE b.listing_id = l.id
        AND b.status = 'CONFIRMED'
        AND b.start_date < DATE '2027-02-01'
        AND b.end_date > DATE '2026-12-01'
  )
ORDER BY l.created_at DESC
LIMIT 10;