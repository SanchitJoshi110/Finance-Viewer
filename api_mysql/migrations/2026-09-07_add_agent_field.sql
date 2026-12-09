-- Run this once in phpMyAdmin against the production `MultiproViewer`
-- database, on the `login` table.
--
-- Adds the Agent field ('T'/'F') right before IsActive. The
-- NOT NULL DEFAULT 'F' means MySQL automatically backfills every
-- existing row (active or not) to 'F' the moment this column is added
-- — no separate UPDATE needed.
--
-- Placed with `AFTER Phone` to land immediately before IsActive,
-- matching register.php's column order (CompName, Username, Phone,
-- IsActive, ...). If your table's actual physical column order differs
-- from that, adjust the AFTER clause to whatever column truly precedes
-- IsActive before running this.
ALTER TABLE login
  ADD COLUMN Agent CHAR(1) NOT NULL DEFAULT 'F' AFTER Phone;
