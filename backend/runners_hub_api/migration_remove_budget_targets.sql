USE `RUNNERS_HUB`;

ALTER TABLE `users`
  DROP COLUMN `target_budget`,
  DROP COLUMN `target_footwear`,
  DROP COLUMN `target_apparel`,
  DROP COLUMN `target_accessories`;