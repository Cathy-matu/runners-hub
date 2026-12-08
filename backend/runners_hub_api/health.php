<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    header('Allow: GET, OPTIONS');
    api_json_response(['error' => 'Use GET to check the database connection.'], 405);
}

try {
    api_db()->query('SELECT 1');
    api_json_response(['status' => 'ok', 'database' => 'connected']);
} catch (Throwable $error) {
    error_log((string) $error);
    api_json_response(['status' => 'error', 'database' => 'unavailable'], 503);
}