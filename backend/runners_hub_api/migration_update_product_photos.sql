USE `RUNNERS_HUB`;

UPDATE `products`
SET `image_url` = CASE `name`
  WHEN 'AeroStride Carbon Pro' THEN 'assets/products/1.png'
  WHEN 'TerraTrail Grip GTX' THEN 'assets/products/2.png'
  WHEN 'AeroStride Carbon Pro - Volt' THEN 'assets/products/3.png'
  WHEN 'AeroStride Track Flex - Sky Blue' THEN 'assets/products/4.png'
  WHEN 'TerraTrail Edge - Ember' THEN 'assets/products/5.png'
  WHEN 'TempoRise Daily Trainer - Coral' THEN 'assets/products/6.png'
  WHEN 'TrailPace Grip Runner - Lime' THEN 'assets/products/7.png'
  WHEN 'CloudFlow Tempo Runner - Rose' THEN 'assets/products/8.png'
  WHEN 'CityStride Lightweight Trainer - Onyx' THEN 'assets/products/9.png'
  WHEN 'EndurancePro Distance Runner - Blue' THEN 'assets/products/10.png'
  WHEN 'Velocity Polarized Shades' THEN 'assets/products/shade1.png'
  WHEN 'Horizon Photochromic Shades' THEN 'assets/products/shade2.png'
  WHEN 'Velocity Sport Wrap - Lime' THEN 'assets/products/shade3.png'
  WHEN 'Horizon Photochromic - Rose' THEN 'assets/products/shade2.png'
  WHEN 'PaceSplit 5" Running Shorts' THEN 'assets/products/shorts1.png'
  WHEN 'PaceSplit 2-in-1 - Citrus' THEN 'assets/products/shorts2.png'
  WHEN 'PaceSplit Track Short - Crimson' THEN 'assets/products/shorts3.png'
  WHEN 'PaceSplit Training Short - Slate' THEN 'assets/products/shorts4.png'
  WHEN 'PaceSplit Race Short - Blue' THEN 'assets/products/shorts5.png'
  WHEN 'Summit 12L Hydration Vest' THEN 'assets/products/RunningVest.png'
  WHEN 'SummitLite 8L Vest - Alpine' THEN 'assets/products/runningvest2.png'
  WHEN 'SummitLite 5L Vest - Moss' THEN 'assets/products/runningvest3.png'
  WHEN 'SummitLite 10L Vest - Ember' THEN 'assets/products/runningvest4.png'
  WHEN 'FinishLine 24-Medal Hanger' THEN 'assets/products/MedalHolder.png'
  WHEN 'Marathon Wall Display Rack' THEN 'assets/products/MedalRUN.png'
  WHEN 'FinishLine 36-Medal Rack - Bronze' THEN 'assets/products/MedalHolder.png'
  ELSE `image_url`
END
WHERE `name` IN (
  'AeroStride Carbon Pro',
  'TerraTrail Grip GTX',
  'AeroStride Carbon Pro - Volt',
  'AeroStride Track Flex - Sky Blue',
  'TerraTrail Edge - Ember',
  'TempoRise Daily Trainer - Coral',
  'TrailPace Grip Runner - Lime',
  'CloudFlow Tempo Runner - Rose',
  'CityStride Lightweight Trainer - Onyx',
  'EndurancePro Distance Runner - Blue',
  'Velocity Polarized Shades',
  'Horizon Photochromic Shades',
  'Velocity Sport Wrap - Lime',
  'Horizon Photochromic - Rose',
  'PaceSplit 5" Running Shorts',
  'PaceSplit 2-in-1 - Citrus',
  'PaceSplit Track Short - Crimson',
  'PaceSplit Training Short - Slate',
  'PaceSplit Race Short - Blue',
  'Summit 12L Hydration Vest',
  'SummitLite 8L Vest - Alpine',
  'SummitLite 5L Vest - Moss',
  'SummitLite 10L Vest - Ember',
  'FinishLine 24-Medal Hanger',
  'Marathon Wall Display Rack',
  'FinishLine 36-Medal Rack - Bronze'
);

UPDATE `products`
SET `name` = CASE `name`
      WHEN 'FinishLine 24-Medal Hanger' THEN 'FinishLine 24-Medal Holder'
      WHEN 'Marathon Wall Display Rack' THEN 'Marathon Medal Holder'
      WHEN 'FinishLine 36-Medal Rack - Bronze'
        THEN 'FinishLine 36-Medal Holder - Bronze'
      ELSE `name`
    END,
    `category` = 'Medal Holders'
WHERE `category` = 'Medal Hangers';

INSERT INTO `products`
  (`name`, `category`, `colorway`, `size_spec`, `image_url`, `price_kes`,
   `weight_grams`, `stock`, `rating`)
SELECT items.`name`, items.`category`, items.`colorway`, items.`size_spec`,
       items.`image_url`, items.`price_kes`, items.`weight_grams`,
       items.`stock`, items.`rating`
FROM (
  SELECT 'TempoRise Daily Trainer - Coral' AS `name`, 'Shoes' AS `category`,
    'Coral / White' AS `colorway`, 'EU 38-46 · Daily Cushion' AS `size_spec`,
    'assets/products/6.png' AS `image_url`, 11800 AS `price_kes`,
    236 AS `weight_grams`, 14 AS `stock`, 4.7 AS `rating`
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
  UNION ALL SELECT 'PaceSplit Training Short - Slate', 'Shorts', 'Slate / Black',
    'S-XL · Secure Zip Pocket', 'assets/products/shorts4.png',
    3500, 118, 18, 4.7
  UNION ALL SELECT 'PaceSplit Race Short - Blue', 'Shorts', 'Blue / White',
    'S-XXL · Lightweight Split Hem', 'assets/products/shorts5.png',
    3200, 105, 22, 4.6
  UNION ALL SELECT 'SummitLite 10L Vest - Ember', 'Vests', 'Ember / Graphite',
    'S-XL · Dual Flask Ready', 'assets/products/runningvest4.png',
    9200, 185, 11, 4.8
) AS items
WHERE NOT EXISTS (
  SELECT 1 FROM `products` existing WHERE existing.`name` = items.`name`
);
