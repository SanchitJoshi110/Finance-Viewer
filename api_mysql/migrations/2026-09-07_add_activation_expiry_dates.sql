-- Run this once in phpMyAdmin against the production `MultiproViewer`
-- database, on the `login` table.

-- 1. Add the two new columns.
ALTER TABLE login
  ADD COLUMN ActivationDate DATE NULL,
  ADD COLUMN ExpiryDate DATE NULL;

-- 2. Backfill: every currently-active user gets a fresh 365-day window
--    starting today, so nobody who's already active gets retroactively
--    expired by this change. New activations from here on get their own
--    dates stamped automatically by admin_set_status.php.
UPDATE login
SET ActivationDate = CURDATE(),
    ExpiryDate = DATE_ADD(CURDATE(), INTERVAL 365 DAY)
WHERE IsActive = 1;
