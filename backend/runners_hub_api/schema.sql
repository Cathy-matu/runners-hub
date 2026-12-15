CREATE DATABASE IF NOT EXISTS `RUNNERS_HUB`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `RUNNERS_HUB`;

CREATE TABLE IF NOT EXISTS users (
  id INT(11) NOT NULL AUTO_INCREMENT,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(100) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  focus VARCHAR(20) NOT NULL DEFAULT 'daily',
  shoe_size_eu DECIMAL(4,1) NOT NULL DEFAULT 42.0,
  weekly_km DECIMAL(5,1) NOT NULL DEFAULT 30.0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email),
  CONSTRAINT chk_users_focus CHECK (focus IN ('race', 'daily', 'trail'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS api_tokens (
  token_hash CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  user_id INT(11) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NOT NULL,
  revoked_at DATETIME DEFAULT NULL,
  PRIMARY KEY (token_hash),
  KEY idx_api_tokens_user_id (user_id),
  CONSTRAINT fk_api_tokens_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS products (
  id INT(11) NOT NULL AUTO_INCREMENT,
  name VARCHAR(150) NOT NULL,
  category VARCHAR(60) NOT NULL,
  colorway VARCHAR(80) NOT NULL DEFAULT 'Assorted',
  size_spec VARCHAR(120) NOT NULL DEFAULT 'One Size',
  image_url VARCHAR(500) DEFAULT NULL,
  price_kes INT(11) NOT NULL,
  weight_grams FLOAT NOT NULL DEFAULT 200,
  stock INT(11) NOT NULL DEFAULT 10,
  rating DECIMAL(2,1) NOT NULL DEFAULT 4.8,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS cart_items (
  id INT(11) NOT NULL AUTO_INCREMENT,
  user_id INT(11) NOT NULL,
  product_id INT(11) NOT NULL,
  added_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  quantity INT(11) NOT NULL DEFAULT 1,
  selected_size VARCHAR(40) NOT NULL DEFAULT 'One Size',
  calculated_subtotal INT(11) NOT NULL,
  PRIMARY KEY (id),
  KEY idx_cart_items_user_id (user_id),
  KEY idx_cart_items_product_id (product_id),
  CONSTRAINT fk_cart_items_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE,
  CONSTRAINT fk_cart_items_product
    FOREIGN KEY (product_id) REFERENCES products (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS cart_days (
  user_id INT(11) NOT NULL,
  bag_date DATE NOT NULL,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, bag_date),
  CONSTRAINT fk_cart_days_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS orders (
  id INT(11) NOT NULL AUTO_INCREMENT,
  user_id INT(11) NOT NULL,
  order_number VARCHAR(32) NOT NULL,
  item_count INT(11) NOT NULL,
  total_kes INT(11) NOT NULL,
  status VARCHAR(32) NOT NULL DEFAULT 'Confirmed',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_orders_number (order_number),
  KEY idx_orders_user_id (user_id),
  CONSTRAINT fk_orders_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS order_items (
  id INT(11) NOT NULL AUTO_INCREMENT,
  order_id INT(11) NOT NULL,
  product_id INT(11) NOT NULL,
  product_name VARCHAR(150) NOT NULL,
  selected_size VARCHAR(40) NOT NULL,
  quantity INT(11) NOT NULL,
  unit_price_kes INT(11) NOT NULL,
  line_total_kes INT(11) NOT NULL,
  PRIMARY KEY (id),
  KEY idx_order_items_order_id (order_id),
  CONSTRAINT fk_order_items_order
    FOREIGN KEY (order_id) REFERENCES orders (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

-- Seed Starter Running Gear Catalog
INSERT INTO products
  (name, category, colorway, size_spec, image_url, price_kes, weight_grams, stock, rating)
SELECT items.name, items.category, items.colorway, items.size_spec, items.image_url,
       items.price_kes, items.weight_grams, items.stock, items.rating
FROM (
  SELECT 'AeroStride Carbon Pro' AS name, 'Shoes' AS category,
    'Cloud / Charcoal' AS colorway,
         'EU 39-45 · Carbon Plate' AS size_spec,
    'assets/products/1.png' AS image_url,
         18500 AS price_kes, 205 AS weight_grams, 14 AS stock, 4.9 AS rating
  UNION ALL SELECT 'TerraTrail Grip GTX', 'Shoes', 'Volt / Forest',
    'EU 38-46 · Trail Lug', 'assets/products/2.png',
    15200, 268, 9, 4.8
  UNION ALL SELECT 'Velocity Polarized Shades', 'Shades', 'Cobalt',
    'UV400 · Anti-Bounce Frame', 'assets/products/shade1.png',
    4200, 24, 22, 4.8
  UNION ALL SELECT 'Horizon Photochromic Shades', 'Shades', 'Smoke / Ice',
    'Auto-Tint · Ventilated', 'assets/products/shade2.png',
    5800, 26, 11, 4.9
  UNION ALL SELECT 'PaceSplit 5" Running Shorts', 'Shorts', 'Onyx',
    'S-XL · Built-in Liner', 'assets/products/shorts1.png',
    3400, 115, 28, 4.7
  UNION ALL SELECT 'Summit 12L Hydration Vest', 'Vests', 'Alpine / Ember',
    'S/M/L · Dual 500ml Flasks', 'assets/products/RunningVest.png',
    9600, 190, 12, 4.9
  UNION ALL SELECT 'Tempo Aero Race Kit', 'Outfits', 'Cobalt / Coral',
    'S-XL · Singlet & Half-Tight', 'assets/products/pexels_activewear.jpg',
    8900, 175, 15, 4.8
  UNION ALL SELECT 'FinishLine 24-Medal Holder', 'Medal Holders', 'Gold',
    'Brushed Steel · 45 cm', 'assets/products/MedalHolder.png',
    3200, 680, 19, 4.9
  UNION ALL SELECT 'Marathon Medal Holder', 'Medal Holders', 'Graphite',
    'Steel + Bib Clips · 36 Medals', 'assets/products/MedalRUN.png',
    4500, 840, 10, 5.0
  UNION ALL SELECT 'ZeroBlister Merino Socks', 'Accessories', 'Lime / Black',
    'EU 36-46 · 2-Pack', 'assets/products/pexels_lacing_shoes.jpg',
    1800, 65, 40, 4.8
  UNION ALL SELECT 'AeroStride Carbon Pro - Volt', 'Shoes', 'Volt / Black',
    'EU 39-45 · Carbon Plate', 'assets/products/3.png',
    18700, 202, 10, 4.9
  UNION ALL SELECT 'AeroStride Track Flex - Sky Blue', 'Shoes', 'Sky Blue / White',
    'EU 38-46 · Daily Cushion', 'assets/products/4.png',
    12400, 238, 18, 4.7
  UNION ALL SELECT 'TerraTrail Edge - Ember', 'Shoes', 'Ember / Graphite',
    'EU 39-46 · Rugged Grip', 'assets/products/5.png',
    14600, 274, 8, 4.8
  UNION ALL SELECT 'TempoRise Daily Trainer - Coral', 'Shoes', 'Coral / White',
    'EU 38-46 · Daily Cushion', 'assets/products/6.png',
    11800, 236, 14, 4.7
  UNION ALL SELECT 'TrailPace Grip Runner - Lime', 'Shoes', 'Lime / Graphite',
    'EU 39-46 · Trail Lug', 'assets/products/7.png',
    14200, 268, 9, 4.8
  UNION ALL SELECT 'CloudFlow Tempo Runner - Rose', 'Shoes', 'Rose / White',
    'EU 38-45 · Responsive Cushion', 'assets/products/8.png',
    13600, 228, 13, 4.7
  UNION ALL SELECT 'CityStride Lightweight Trainer - Onyx', 'Shoes', 'Onyx / Volt',
    'EU 38-46 · Lightweight Mesh', 'assets/products/9.png',
    10900, 214, 18, 4.6
  UNION ALL SELECT 'EndurancePro Distance Runner - Blue', 'Shoes', 'Blue / White',
    'EU 39-46 · Max Cushion', 'assets/products/10.png',
    15900, 248, 12, 4.8
  UNION ALL SELECT 'Velocity Sport Wrap - Lime', 'Shades', 'Lime / Smoke',
    'UV400 · Polarized Lens', 'assets/products/shade3.png',
    3900, 23, 16, 4.6
  UNION ALL SELECT 'Horizon Photochromic - Rose', 'Shades', 'Rose / Bronze',
    'Auto-Tint · Anti-Fog', 'assets/products/shade2.png',
    6100, 25, 12, 4.9
  UNION ALL SELECT 'PaceSplit 2-in-1 - Citrus', 'Shorts', 'Citrus / Black',
    'XS-XL · Zip Pocket', 'assets/products/shorts2.png',
    3600, 120, 21, 4.8
  UNION ALL SELECT 'PaceSplit Track Short - Crimson', 'Shorts', 'Crimson / White',
    'S-XXL · Split Hem', 'assets/products/shorts3.png',
    3300, 108, 24, 4.7
  UNION ALL SELECT 'PaceSplit Training Short - Slate', 'Shorts', 'Slate / Black',
    'S-XL · Secure Zip Pocket', 'assets/products/shorts4.png',
    3500, 118, 18, 4.7
  UNION ALL SELECT 'PaceSplit Race Short - Blue', 'Shorts', 'Blue / White',
    'S-XXL · Lightweight Split Hem', 'assets/products/shorts5.png',
    3200, 105, 22, 4.6
  UNION ALL SELECT 'SummitLite 8L Vest - Alpine', 'Vests', 'Alpine / Cobalt',
    'XS-L · Dual 500ml Flasks', 'assets/products/runningvest2.png',
    8900, 182, 13, 4.9
  UNION ALL SELECT 'SummitLite 5L Vest - Moss', 'Vests', 'Moss / Black',
    'S-XL · Soft Flask Ready', 'assets/products/runningvest3.png',
    7200, 165, 17, 4.7
  UNION ALL SELECT 'SummitLite 10L Vest - Ember', 'Vests', 'Ember / Graphite',
    'S-XL · Dual Flask Ready', 'assets/products/runningvest4.png',
    9200, 185, 11, 4.8
  UNION ALL SELECT 'Tempo Aero Singlet - Electric Blue', 'Outfits', 'Electric Blue / Black',
    'XS-XL · Mesh Back', 'assets/products/pexels_city_run_pair.jpg',
    3900, 96, 20, 4.8
  UNION ALL SELECT 'Tempo Race Set - Crimson', 'Outfits', 'Crimson / White',
    'S-XXL · Singlet & Short', 'assets/products/pexels_activewear.jpg',
    9400, 188, 14, 4.9
  UNION ALL SELECT 'PaceTrack GPS Watch - Onyx', 'Accessories', 'Onyx / Volt',
    'GPS · 10-Day Battery', 'assets/products/pexels_running_watch.jpg',
    12500, 42, 9, 4.8
  UNION ALL SELECT 'PaceTrack GPS Watch - Glacier', 'Accessories', 'Glacier / Cobalt',
    'GPS · Heart Rate · 14-Day Battery', 'assets/products/pexels_sport_watch.jpg',
    15900, 45, 7, 4.9
  UNION ALL SELECT 'Sprint Visor - Lemon', 'Accessories', 'Lemon / White',
    'One Size · Reflective Trim', 'assets/products/pexels_road_runner.jpg',
    2200, 48, 25, 4.6
  UNION ALL SELECT 'AeroDry Socks - Violet', 'Accessories', 'Violet / White',
    'EU 36-46 · 2-Pack', 'assets/products/pexels_lacing_shoes.jpg',
    1600, 58, 34, 4.7
  UNION ALL SELECT 'FinishLine 36-Medal Holder - Bronze', 'Medal Holders', 'Bronze / Black',
    'Steel · 36 Medals · Bib Rail', 'assets/products/MedalHolder.png',
    4900, 910, 8, 4.9
  UNION ALL SELECT 'Marathon Belt - Coral', 'Accessories', 'Coral / Black',
    'S-L · 6-Point Bib Hold', 'assets/products/pexels_marathon.jpg',
    2800, 72, 19, 4.6
) AS items
WHERE NOT EXISTS (
  SELECT 1 FROM products existing WHERE existing.name = items.name
);
