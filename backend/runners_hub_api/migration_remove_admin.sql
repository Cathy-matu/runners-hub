USE `RUNNERS_HUB`;

DELETE FROM `users` WHERE `is_admin` = 1;

ALTER TABLE `users`
  DROP COLUMN `is_admin`;