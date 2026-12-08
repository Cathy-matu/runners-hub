<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    header('Allow: GET, OPTIONS');
    api_json_response(['error' => 'Use GET to list running gear products.'], 405);
}

try {
    $result = api_db()->query(
        'SELECT id, name, category, colorway, size_spec, image_url,
                price_kes, weight_grams, stock, rating
         FROM products ORDER BY id DESC'
    );
    $products = [];
    while ($row = $result->fetch_assoc()) {
        $products[] = api_product_record($row);
    }
    api_json_response($products);
} catch (Throwable $error) {
    error_log((string) $error);
    api_json_response(['error' => 'Could not load products from the database.'], 500);
}
