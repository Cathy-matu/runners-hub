USE `RUNNERS_HUB`;

ALTER TABLE `products`
  ADD COLUMN `colorway` VARCHAR(80) NOT NULL DEFAULT 'Assorted' AFTER `category`;

UPDATE `products`
SET `colorway` = 'Cloud / Charcoal',
    `image_url` = 'assets/products/pexels_shoe_neutral.jpg'
WHERE `name` = 'AeroStride Carbon Pro';

UPDATE `products`
SET `colorway` = 'Volt / Forest',
    `image_url` = 'assets/products/pexels_trail_run.jpg'
WHERE `name` = 'TerraTrail Grip GTX';

UPDATE `products`
SET `colorway` = 'Cobalt',
    `image_url` = 'assets/products/pexels_sport_eyewear.jpg'
WHERE `name` = 'Velocity Polarized Shades';

UPDATE `products`
SET `colorway` = 'Smoke / Ice',
    `image_url` = 'assets/products/pexels_sport_eyewear.jpg'
WHERE `name` = 'Horizon Photochromic Shades';

UPDATE `products`
SET `colorway` = 'Onyx',
    `image_url` = 'assets/products/pexels_running_shorts.jpg'
WHERE `name` = 'PaceSplit 5" Running Shorts';

UPDATE `products`
SET `colorway` = 'Alpine / Ember',
    `image_url` = 'assets/products/pexels_hydration_pack.jpg'
WHERE `name` = 'Summit 12L Hydration Vest';

UPDATE `products`
SET `colorway` = 'Cobalt / Coral',
    `image_url` = 'assets/products/pexels_activewear.jpg'
WHERE `name` = 'Tempo Aero Race Kit';

UPDATE `products`
SET `colorway` = 'Gold',
    `image_url` = 'assets/products/pexels_race_medal.jpg'
WHERE `name` = 'FinishLine 24-Medal Hanger';

UPDATE `products`
SET `colorway` = 'Graphite',
    `image_url` = 'assets/products/pexels_marathon.jpg'
WHERE `name` = 'Marathon Wall Display Rack';

UPDATE `products`
SET `colorway` = 'Lime / Black',
    `image_url` = 'assets/products/pexels_lacing_shoes.jpg'
WHERE `name` = 'ZeroBlister Merino Socks';